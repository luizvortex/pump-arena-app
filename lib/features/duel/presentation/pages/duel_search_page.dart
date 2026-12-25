import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/keep_screen_on.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../pose/domain/exercise.dart';
import '../../domain/duel.dart';
import '../../domain/duel_gateway.dart';
import '../widgets/search_portal.dart';
import '../widgets/versus_view.dart';

/// Espera um rival, mostra quem é e entrega o duelo.
class DuelSearchPage extends StatefulWidget {
  const DuelSearchPage({
    super.key,
    required this.gateway,
    required this.training,
    required this.exercise,
    required this.card,
    required this.onMatch,
  });

  /// Onde procurar primeiro.
  final DuelGateway gateway;

  /// Oferecido quando a busca demora ou falha.
  final DuelGateway training;
  final Exercise exercise;
  final DuelCard card;

  /// Chamado uma vez. Deve trocar esta tela pela do duelo.
  final void Function(BuildContext context, DuelGateway gateway, Duel duel)
  onMatch;

  @override
  State<DuelSearchPage> createState() => _DuelSearchPageState();
}

class _DuelSearchPageState extends State<DuelSearchPage> {
  /// Depois disso, sugere treinar enquanto não aparece ninguém.
  static const _patience = 30;
  static const _versus = Duration(milliseconds: 1800);

  /// O que a tela do duelo precisa ter antes do início.
  static const _margin = Duration(seconds: 3);

  late DuelGateway _gateway = widget.gateway;

  /// Só a resposta da última busca vale.
  int _search = 0;
  bool _searching = false;
  int _seconds = 0;
  DuelError? _error;
  Duel? _duel;
  bool _handed = false;
  bool _awake = false;
  Timer? _clock;
  Timer? _handOver;

  @override
  void initState() {
    super.initState();
    unawaited(_find());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _handOver?.cancel();
    unawaited(_leave());
    _keepAwake(false);
    super.dispose();
  }

  /// A pessoa apoia o celular e espera: a tela não pode apagar.
  void _keepAwake(bool on) {
    if (on == _awake) return;
    _awake = on;
    unawaited(keepScreenOn(on));
  }

  Future<void> _find() async {
    final search = ++_search;
    _keepAwake(true);
    _searching = true;
    _seconds = 0;
    _error = null;
    _clock?.cancel();
    _clock = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _seconds++),
    );
    Duel? duel;
    var error = DuelError.unknown;
    try {
      duel = await _gateway.find(widget.exercise, widget.card);
    } on DuelFailure catch (failure) {
      error = failure.error;
    } on Object catch (failure) {
      debugPrint('Busca de rival falhou: $failure');
    }
    if (!mounted || search != _search) return;
    _searching = false;
    _clock?.cancel();
    if (duel == null) {
      _keepAwake(false);
      setState(() => _error = error);
      return;
    }
    unawaited(HapticFeedback.heavyImpact());
    setState(() => _duel = duel);
    // Se a resposta demorou a chegar, a apresentação encurta.
    final spare = duel.startsAt.difference(DateTime.now()) - _margin;
    _handOver = Timer(
      spare < Duration.zero
          ? Duration.zero
          : spare < _versus
          ? spare
          : _versus,
      () {
        setState(() => _handed = true);
        widget.onMatch(context, _gateway, duel!);
      },
    );
  }

  /// Sai da fila, se ainda estiver nela.
  Future<void> _leave() async {
    if (!_searching) return;
    _searching = false;
    _search++;
    try {
      await _gateway.leave();
    } on Object catch (failure) {
      debugPrint('Saída da fila não confirmada: $failure');
    }
  }

  void _cancel() {
    unawaited(_leave());
    Navigator.of(context).pop();
  }

  void _retry() => setState(() => unawaited(_find()));

  void _train() {
    unawaited(_leave());
    setState(() {
      _gateway = widget.training;
      unawaited(_find());
    });
  }

  @override
  Widget build(BuildContext context) {
    final duel = _duel;
    return PopScope(
      // Com o rival na tela, o duelo já está combinado.
      canPop: duel == null || _handed,
      onPopInvokedWithResult: (popped, _) {
        if (popped) unawaited(_leave());
      },
      child: Scaffold(
        body: duel == null ? _searchView(context) : VersusView(duel: duel),
      ),
    );
  }

  Widget _searchView(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        'assets/game/story/1-fenda.webp',
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
      ),
      const ColoredBox(color: Color(0xC407090F)),
      SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight;
            final portal = SearchPortal(
              avatar: widget.card.avatar,
              size: wide
                  ? box.maxHeight.clamp(120, 320)
                  : (box.maxHeight * 0.42).clamp(170, box.maxWidth),
              searching: _error == null,
            );
            final details = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _error == null ? _waiting() : _failed(_error!),
            );
            if (wide) {
              return Row(
                children: [
                  Expanded(child: Center(child: portal)),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Center(child: SingleChildScrollView(child: details)),
                  ),
                ],
              );
            }
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    portal,
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: details,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
  );

  List<Widget> _waiting() {
    final text = Theme.of(context).textTheme;
    final minutes = _seconds ~/ 60;
    final seconds = '${_seconds % 60}'.padLeft(2, '0');
    return [
      _title(
        _gateway.training ? 'TREINO' : 'DUELO',
        _gateway.training ? 'PREPARANDO RIVAL' : 'PROCURANDO RIVAL',
      ),
      const SizedBox(height: 10),
      Semantics(
        label: 'Tempo de espera',
        child: Text(
          '$minutes:$seconds',
          textAlign: TextAlign.center,
          style: text.displayLarge?.copyWith(
            fontSize: 54,
            height: 1,
            color: AppColors.ice,
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (!_gateway.training && _seconds >= _patience) ...[
        SurfaceCard(
          border: AppColors.gold.withValues(alpha: 0.5),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            children: [
              Text(
                'Ninguém apareceu ainda. A busca continua, '
                'mas você pode treinar se preferir.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(fontSize: 15),
              ),
              TextButton(
                onPressed: _train,
                style: TextButton.styleFrom(foregroundColor: AppColors.gold),
                child: const Text(
                  'Treinar com rival simulado',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ] else ...[
        Text(
          'Deixe o celular apoiado e espaço livre para o exercício.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 22),
      ],
      OutlinedButton(onPressed: _cancel, child: const Text('CANCELAR')),
    ];
  }

  List<Widget> _failed(DuelError error) => [
    _title('DUELO', 'BUSCA PARADA'),
    const SizedBox(height: 10),
    Semantics(
      liveRegion: true,
      child: Text(
        error.message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ),
    const SizedBox(height: 24),
    // Sem conta ou sem fôlego, tentar de novo não adianta.
    if (error == DuelError.signedOut || error == DuelError.breathless)
      ElevatedButton(onPressed: _cancel, child: const Text('VOLTAR'))
    else ...[
      ElevatedButton(onPressed: _retry, child: const Text('TENTAR DE NOVO')),
      const SizedBox(height: 10),
      OutlinedButton(onPressed: _cancel, child: const Text('Voltar')),
    ],
    if (!_gateway.training) ...[
      const SizedBox(height: 4),
      TextButton(
        onPressed: _train,
        child: const Text(
          'Treinar com rival simulado',
          textAlign: TextAlign.center,
        ),
      ),
    ],
  ];

  Widget _title(String kind, String title) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          '$kind  ·  ${widget.exercise.singular.toUpperCase()}',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            fontSize: 13,
            letterSpacing: 2,
            color: AppColors.ice,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title, style: text.displayLarge?.copyWith(fontSize: 38)),
        ),
      ],
    );
  }
}
