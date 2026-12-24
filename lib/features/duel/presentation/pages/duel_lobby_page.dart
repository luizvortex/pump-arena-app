import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../hunter/presentation/widgets/class_emblem.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/domain/ranked.dart';
import '../../domain/duel.dart';
import '../../domain/duel_gateway.dart';
import '../widgets/hex_avatar.dart';
import '../widgets/mode_card.dart';
import 'duel_search_page.dart';

/// Antes do duelo: quem sou eu, qual exercício e a busca do rival.
class DuelLobbyPage extends StatefulWidget {
  const DuelLobbyPage({
    super.key,
    required this.online,
    required this.training,
    required this.card,
    required this.onMatch,
    this.exercise,
    this.onSignIn,
  });

  /// Nulo enquanto o app não tem servidor de duelos.
  final DuelGateway? online;
  final DuelGateway training;
  final DuelCard card;

  /// O que começa escolhido; nulo para o da classe.
  final Exercise? exercise;

  /// Recebe o contexto da tela de busca, que deve ser substituída, e o
  /// gateway que achou o rival.
  final void Function(BuildContext context, DuelGateway gateway, Duel duel)
  onMatch;
  final VoidCallback? onSignIn;

  @override
  State<DuelLobbyPage> createState() => _DuelLobbyPageState();
}

class _DuelLobbyPageState extends State<DuelLobbyPage> {
  late Exercise _exercise =
      widget.exercise ?? widget.card.hunterClass.specialty;

  /// Nulos enquanto carrega.
  DuelRecord? _record;
  DuelError? _error;

  /// Só a resposta do último pedido vale.
  int _request = 0;
  bool _onTop = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ao voltar de um duelo ou do login, as runas podem ter mudado.
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (onTop && !_onTop) unawaited(_load());
    _onTop = onTop;
  }

  Future<void> _load() async {
    final online = widget.online;
    if (online == null) return;
    final request = ++_request;
    DuelRecord? record;
    DuelError? error;
    try {
      record = await online.record();
    } on DuelFailure catch (failure) {
      error = failure.error;
    } on Object catch (failure) {
      debugPrint('Histórico de duelos não lido: $failure');
      error = DuelError.unknown;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _record = record;
      _error = error;
    });
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_load());
  }

  void _search(DuelGateway gateway) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DuelSearchPage(
        gateway: gateway,
        training: widget.training,
        exercise: _exercise,
        card: widget.card,
        onMatch: widget.onMatch,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height && size.width >= 640;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        // Some sobre a arte; ao rolar, cobre o que passa por baixo.
        backgroundColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.scrolledUnder)
              ? AppColors.ink
              : Colors.transparent,
        ),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: wide ? _title(32) : null,
      ),
      body: wide ? _wide() : _tall(),
    );
  }

  Widget _tall() {
    final short = MediaQuery.sizeOf(context).height < 700;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Stack(
              children: [
                const _BoltArt(),
                SafeArea(
                  bottom: false,
                  child: _narrow(
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, short ? 0 : 28, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _title(short ? 44 : 56),
                          const SizedBox(height: 14),
                          ..._profile(),
                          const SizedBox(height: 22),
                          ..._modes(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.ink,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: _narrow(_actions()),
          ),
        ),
      ],
    );
  }

  /// Deitado: quem sou eu e os botões à esquerda, exercícios à direita.
  Widget _wide() => Stack(
    children: [
      const Opacity(opacity: 0.45, child: _BoltArt()),
      Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: SafeArea(
                    right: false,
                    bottom: false,
                    minimum: const EdgeInsets.symmetric(horizontal: 20),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _profile(),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  right: false,
                  minimum: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: _actions(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SafeArea(
              left: false,
              // A barra do alto é transparente e não tem nada deste lado.
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  0,
                  MediaQuery.viewPaddingOf(context).top + 20,
                  20,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _modes(),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _title(double size) => Text(
    'DUELO',
    style: Theme.of(context).textTheme.displayLarge?.copyWith(
      fontSize: size,
      height: 1,
      shadows: const [Shadow(color: AppColors.ink, blurRadius: 16)],
    ),
  );

  Widget _narrow(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: child,
    ),
  );

  List<Widget> _profile() {
    final text = Theme.of(context).textTheme;
    final card = widget.card;
    return [
      Row(
        children: [
          HexAvatar(avatar: card.avatar, color: AppColors.ice, size: 112),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    ClassEmblem(hunterClass: card.hunterClass, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        card.hunterClass.label,
                        style: text.labelLarge?.copyWith(fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _status(),
    ];
  }

  bool get _noQuota => _record?.ranked.duelsLeft == 0;

  Widget _status() {
    if (widget.online == null) {
      return const _Notice(
        icon: Icons.cloud_off_outlined,
        title: 'Duelo online ainda não disponível',
        text:
            'O app ainda não está ligado ao servidor de duelos. '
            'Por enquanto, treine com um rival simulado.',
      );
    }
    return switch (_error) {
      DuelError.signedOut => _Notice(
        icon: Icons.lock_outline,
        title: DuelError.signedOut.message,
        text:
            'Suas runas ficam na conta. '
            'O treino com rival simulado não precisa dela.',
      ),
      final error? => _Notice(
        icon: Icons.wifi_off,
        title: 'Suas runas não abriram',
        text: error.message,
        onRetry: _retry,
      ),
      null when _noQuota => _Notice(
        icon: Icons.nights_stay_outlined,
        title: _record!.ranked.weekOver
            ? 'Os duelos desta semana acabaram'
            : 'Os duelos de hoje acabaram',
        text: DuelError.quota.message,
      ),
      null => _RecordStrip(_record),
    };
  }

  List<Widget> _modes() {
    final text = Theme.of(context).textTheme;
    return [
      Text(
        'ESCOLHA O EXERCÍCIO',
        style: text.labelLarge?.copyWith(
          fontSize: 13,
          letterSpacing: 2,
          color: AppColors.ice,
        ),
      ),
      const SizedBox(height: 10),
      for (final exercise in Exercise.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ModeCard(
            exercise: exercise,
            selected: exercise == _exercise,
            onTap: () => setState(() => _exercise = exercise),
          ),
        ),
      const SizedBox(height: 8),
      const _Fact(
        Icons.timer_outlined,
        '60 segundos. Quem fizer mais repetições vence.',
      ),
      const SizedBox(height: 10),
      const _Fact(
        Icons.auto_awesome_outlined,
        'Vitória acende ${Ranked.winRunes} runas; derrota apaga '
        '${Ranked.lossRunes}. Ninguém cai de andar.',
      ),
      const SizedBox(height: 10),
      const _Fact(
        Icons.videocam_off_outlined,
        'O rival vê seu nome, avatar, classe e placar. '
        'Nunca o vídeo.',
      ),
    ];
  }

  Widget _actions() {
    final online = widget.online;
    final signedOut = _error == DuelError.signedOut;
    final signIn = widget.onSignIn;
    void train() => _search(widget.training);

    final (label, icon, action) = switch (online) {
      final online? when !signedOut && !_noQuota => (
        'PROCURAR RIVAL',
        Icons.bolt,
        () => _search(online),
      ),
      _? when signedOut && signIn != null => (
        'ENTRAR NA CONTA',
        Icons.login,
        signIn,
      ),
      _ => ('TREINAR COM RIVAL SIMULADO', Icons.smart_toy_outlined, train),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: action,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 24),
                const SizedBox(width: 8),
                Text(label),
              ],
            ),
          ),
        ),
        if (action != train) ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: train,
            child: const Text('Treinar com rival simulado'),
          ),
        ],
      ],
    );
  }
}

/// Runas, vitórias, derrotas e empates. Nulo enquanto carrega.
class _RecordStrip extends StatelessWidget {
  const _RecordStrip(this.record);

  final DuelRecord? record;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    final cells = [
      (record?.ranked.runes, 'runa', 'runas', AppColors.ice),
      (record?.wins, 'vitória', 'vitórias', AppColors.good),
      (record?.losses, 'derrota', 'derrotas', AppColors.danger),
      (record?.draws, 'empate', 'empates', AppColors.text),
    ];
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: record == null ? 'Carregando suas runas' : null,
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
        child: Row(
          children: [
            for (final (value, one, many, color) in cells)
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value == null ? '...' : '$value',
                          style: text.displayLarge?.copyWith(
                            fontSize: 30,
                            height: 1.1,
                            color: value == null ? AppColors.muted : color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value == 1 ? one : many,
                          style: text.bodyLarge?.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.text,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return SurfaceCard(
      border: AppColors.line,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon, color: AppColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: styles.labelLarge?.copyWith(fontSize: 15, height: 1.3),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: styles.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
                ),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: AppColors.ice,
                    ),
                    child: const Text('Tentar de novo'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: AppColors.gold),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
        ),
      ),
    ],
  );
}

/// O raio que abriu os portais, sumindo no fundo.
class _BoltArt extends StatelessWidget {
  const _BoltArt();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 330,
    width: double.infinity,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/game/story/1-fenda.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.85),
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.5, 1],
              colors: [Color(0x3307090F), Color(0x8007090F), AppColors.ink],
            ),
          ),
        ),
      ],
    ),
  );
}
