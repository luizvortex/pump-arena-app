import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../duel/domain/duel.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import '../pages/clan_form_page.dart';
import '../pages/clan_view_page.dart';
import 'clan_card.dart';
import 'clan_gate.dart';
import 'clan_parts.dart';

/// Quem ainda não tem clã procura um ou funda o seu.
class NoClanView extends StatefulWidget {
  const NoClanView({
    super.key,
    required this.hall,
    required this.home,
    required this.card,
    required this.gold,
  });

  final ClanHall hall;
  final ClanHome home;
  final DuelCard card;
  final int gold;

  @override
  State<NoClanView> createState() => _NoClanViewState();
}

class _NoClanViewState extends State<NoClanView> {
  static const _typing = Duration(milliseconds: 500);

  final _query = TextEditingController();
  Timer? _timer;
  int _request = 0;
  bool _openOnly = false;

  /// Nulos enquanto carrega.
  List<ClanBrief>? _found;
  ClanError? _error;

  /// Clãs com pedido aberto, para aparecerem mesmo fora da busca.
  final _asked = <String, ClanBrief>{};

  @override
  void initState() {
    super.initState();
    unawaited(_search());
    unawaited(_loadAsked());
  }

  @override
  void didUpdateWidget(NoClanView old) {
    super.didUpdateWidget(old);
    if (old.home.sent.length != widget.home.sent.length ||
        !old.home.sent.containsAll(widget.home.sent)) {
      unawaited(_loadAsked());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    _timer?.cancel();
    final request = ++_request;
    setState(() {
      _found = null;
      _error = null;
    });
    List<ClanBrief>? found;
    ClanError? error;
    try {
      found = await widget.hall.search(_query.text, openOnly: _openOnly);
    } on ClanFailure catch (failure) {
      error = failure.error;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _found = found;
      _error = error;
    });
  }

  Future<void> _loadAsked() async {
    for (final id in widget.home.sent) {
      if (_asked.containsKey(id)) continue;
      try {
        _asked[id] = (await widget.hall.view(id)).brief;
      } on ClanFailure {
        // O pedido segue valendo; só não aparece na lista agora.
      }
      if (!mounted) return;
      setState(() {});
    }
  }

  void _type(String _) {
    _timer?.cancel();
    _timer = Timer(_typing, () => unawaited(_search()));
    // O botão de limpar aparece ou some.
    setState(() {});
  }

  void _view(ClanBrief clan) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ClanViewPage(hall: widget.hall, clan: clan, card: widget.card),
      ),
    ),
  );

  void _create() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClanFormPage(hall: widget.hall, card: widget.card),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final asked = [for (final id in widget.home.sent) ?_asked[id]];
    final searching = _query.text.trim().isNotEmpty;
    return Stack(
      children: [
        const Positioned.fill(
          child: ClanBackdrop('5-portal.webp', strength: 0.6),
        ),
        TabBody(
          children: [
            TabTitle('CLÃ', gold: widget.gold),
            const SizedBox(height: 4),
            const Center(child: CrestFan(size: 116)),
            const SizedBox(height: 8),
            Text(
              'JUNTE-SE A UM CLÃ',
              textAlign: TextAlign.center,
              style: text.displayLarge?.copyWith(fontSize: 34),
            ),
            const SizedBox(height: 2),
            Text(
              'Até 30 Caçadores contra o monstro da semana. Cada treino seu '
              'vira golpe nele.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(
                fontSize: 14,
                height: 1.4,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 16),
            ClanClock(
              widget.home.waitUntil,
              builder: (context, left) => left == null
                  ? SizedBox(
                      height: 74,
                      child: GameButton(
                        title: 'FUNDAR MEU CLÃ',
                        detail: 'Grátis, com o seu brasão',
                        color: AppColors.gold,
                        onTap: _create,
                      ),
                    )
                  : _Wait(left),
            ),
            if (asked.isNotEmpty) ...[
              const ClanHeading('Pedidos enviados', color: AppColors.gold),
              for (final clan in asked)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClanCard(clan, asked: true, onTap: () => _view(clan)),
                ),
            ],
            ClanHeading(searching ? 'Resultado da busca' : 'Clãs recomendados'),
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              maxLength: 24,
              style: text.labelLarge,
              decoration: InputDecoration(
                hintText: 'Nome ou #etiqueta',
                counterText: '',
                prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        icon: const Icon(Icons.close, color: AppColors.muted),
                        onPressed: () {
                          _query.clear();
                          unawaited(_search());
                        },
                      ),
              ),
              onChanged: _type,
              onSubmitted: (_) => unawaited(_search()),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Só os de entrada livre'),
                selected: _openOnly,
                selectedColor: AppColors.chosen,
                checkmarkColor: AppColors.ice,
                onSelected: (on) {
                  _openOnly = on;
                  unawaited(_search());
                },
              ),
            ),
            const SizedBox(height: 8),
            ..._results(asked: asked, searching: searching),
          ],
        ),
      ],
    );
  }

  List<Widget> _results({
    required List<ClanBrief> asked,
    required bool searching,
  }) {
    if (_error case final error?) {
      return [
        ClanNote(
          error.message,
          icon: Icons.wifi_off,
          action: 'TENTAR DE NOVO',
          onTap: _search,
        ),
      ];
    }
    final found = _found;
    if (found == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
        ),
      ];
    }
    final others = [
      for (final clan in found)
        if (!asked.any((a) => a.id == clan.id)) clan,
    ];
    if (others.isEmpty) {
      return [
        ClanNote(
          searching
              ? 'Nenhum clã encontrado. Confira o nome ou a etiqueta.'
              : 'Nenhum clã com vaga por aqui agora. Que tal fundar o primeiro?',
          icon: Icons.travel_explore,
        ),
      ];
    }
    return [
      for (final clan in others)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ClanCard(clan, onTap: () => _view(clan)),
        ),
    ];
  }
}

/// A espera de quem saiu de um clã.
class _Wait extends StatelessWidget {
  const _Wait(this.left);

  final String left;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClanPanel(
      color: AppColors.gold,
      child: Row(
        children: [
          const Icon(Icons.hourglass_bottom, color: AppColors.gold, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Novo clã em $left',
                  style: text.labelLarge?.copyWith(color: AppColors.gold),
                ),
                const SizedBox(height: 2),
                Text(
                  'Quem sai de um clã espera 1 hora para entrar em outro ou '
                  'fundar o seu. Enquanto isso, dá para conhecer os clãs.',
                  style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
