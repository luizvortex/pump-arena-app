import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../ranked/domain/breath.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../../ranked/presentation/pages/ranked_path_page.dart';
import '../../../ranked/presentation/widgets/breath_clock.dart';
import '../../../ranked/presentation/widgets/prize_icon.dart';
import '../../domain/duel.dart';
import '../widgets/hex_avatar.dart';
import '../widgets/rune_change.dart';
import '../widgets/versus_bolt.dart';

/// Fim do duelo: quem venceu, por quanto e o que mudou nas runas.
class DuelResultPage extends StatelessWidget {
  const DuelResultPage({
    super.key,
    required this.duel,
    required this.result,
    required this.onAgain,
    required this.onClose,
  });

  final Duel duel;
  final DuelResult result;
  final VoidCallback onAgain;
  final VoidCallback onClose;

  /// A mesma nos dois arranjos: girar o celular não refaz a contagem.
  Widget get _rating =>
      _Rating(duel, result, key: GlobalObjectKey<State>(result));

  String get _line {
    final DuelScore(:mine, :rival, :rivalLeft) = result.score;
    final exercise = duel.exercise;
    final seconds = Duel.length.inSeconds;
    return switch (result.outcome) {
      DuelOutcome.win when rivalLeft =>
        'O rival saiu antes do fim. A vitória é sua.',
      DuelOutcome.win when mine > rival =>
        'Você fez ${exercise.count(mine - rival)} a mais que o rival.',
      DuelOutcome.win => 'Você venceu o duelo.',
      DuelOutcome.draw when mine == rival && mine > 0 =>
        'Os dois fizeram ${exercise.count(mine)}. Falta o desempate.',
      DuelOutcome.draw => 'Ninguém levou a melhor desta vez.',
      DuelOutcome.loss when mine == 0 =>
        'Nenhuma repetição sua contou. '
            'Confira se a câmera vê seu corpo inteiro e tente de novo.',
      DuelOutcome.loss when rival > mine =>
        'O rival fez ${exercise.count(rival - mine)} a mais. '
            'Você fez $mine em $seconds segundos: '
            'agora sabe o número a bater.',
      DuelOutcome.loss =>
        'O rival levou esta. Você fez ${exercise.count(mine)}: '
            'agora sabe o número a bater.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (title, color) = switch (result.outcome) {
      DuelOutcome.win => ('VITÓRIA', AppColors.gold),
      DuelOutcome.loss => ('DERROTA', AppColors.danger),
      DuelOutcome.draw => ('EMPATE', AppColors.ice),
    };

    final short = MediaQuery.sizeOf(context).height < 700;
    final headline = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${duel.training ? 'TREINO' : 'DUELO'}  ·  '
          '${duel.exercise.singular.toUpperCase()}',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(fontSize: 13, letterSpacing: 2),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            textScaler: TextScaler.noScaling,
            style: text.displayLarge?.copyWith(
              fontSize: short ? 68 : 84,
              height: 1,
              color: color,
              shadows: [
                const Shadow(color: Colors.black, offset: Offset(3, 4)),
                Shadow(color: color.withValues(alpha: 0.7), blurRadius: 32),
              ],
            ),
          ),
        ),
      ],
    );
    final line = Text(
      _line,
      textAlign: TextAlign.center,
      style: text.bodyLarge?.copyWith(color: AppColors.text),
    );
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: onAgain,
          child: BreathClock(
            result.breath ?? const Breath(),
            builder: (context, left, _) =>
                Text(left == 0 ? 'TREINAR' : 'DUELAR DE NOVO'),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(onPressed: onClose, child: const Text('Sair')),
      ],
    );

    return Scaffold(
      body: CustomPaint(
        painter: _RaysPainter(color),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth > box.maxHeight && box.maxWidth >= 600) {
                return Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              headline,
                              const SizedBox(height: 12),
                              _Score(duel, result, size: 104),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              line,
                              const SizedBox(height: 16),
                              _rating,
                              const SizedBox(height: 16),
                              buttons,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, area) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: area.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  headline,
                                  _Score(duel, result, size: short ? 88 : 148),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    child: _rating,
                                  ),
                                  line,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      buttons,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Os dois lados e quantas repetições cada um fez.
class _Score extends StatelessWidget {
  const _Score(this.duel, this.result, {required this.size});

  final Duel duel;
  final DuelResult result;
  final double size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget side(DuelPlayer player, int score, Color color, {required bool me}) {
      final beaten =
          result.outcome == (me ? DuelOutcome.loss : DuelOutcome.win);
      return Expanded(
        child: Semantics(
          label: '${player.card.name}: ${duel.exercise.count(score)}',
          excludeSemantics: true,
          child: Column(
            children: [
              ColorFiltered(
                // Quem perdeu fica na sombra.
                colorFilter: ColorFilter.mode(
                  beaten ? const Color(0xFF7C7C88) : Colors.white,
                  BlendMode.modulate,
                ),
                child: HexAvatar(
                  avatar: player.card.avatar,
                  color: color,
                  size: size,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                me ? 'Você' : player.card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$score',
                  style: text.displayLarge?.copyWith(
                    fontSize: size * 0.52,
                    height: 1.05,
                    color: beaten ? AppColors.muted : color,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: BoltPainter(
              shape: const BoltShape(
                Offset(0.55, -0.04),
                Offset(0.45, 1.02),
                swing: 0.05,
              ),
              width: size * 0.045,
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            side(duel.me, result.score.mine, AppColors.ice, me: true),
            const SizedBox(width: 28),
            side(duel.rival, result.score.rival, AppColors.danger, me: false),
          ],
        ),
      ],
    );
  }
}

/// Runas que contam até o novo total; no treino, só o aviso.
class _Rating extends StatelessWidget {
  const _Rating(this.duel, this.result, {super.key});

  final Duel duel;
  final DuelResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final DuelResult(:ranked, :change, :stage) = result;
    if (ranked == null) {
      return SurfaceCard(
        child: Text(
          'Treino: não vale runas',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(color: AppColors.muted),
        ),
      );
    }
    final many = change.abs();
    final runes = RuneChange(
      label: 'Runas de ${duel.exercise.singular}',
      detail: switch (result.outcome) {
        _ when change > 0 => 'Você acendeu $many',
        _ when change < 0 => many == 1 ? '1 se apagou' : '$many se apagaram',
        DuelOutcome.win => 'Todas já estão acesas',
        DuelOutcome.loss => 'Nenhuma se apagou: seu andar está seguro',
        DuelOutcome.draw => 'Empate não muda as runas',
      },
      runes: ranked.runes,
      change: change,
      color: duel.exercise.color,
    );
    if (stage == null) return runes;
    final prize = Column(
      children: [
        runes,
        const SizedBox(height: 10),
        // O prêmio aparece quando a última runa pousa.
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: RuneChange.durationOf(context, change),
          curve: const Interval(0.88, 1),
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: SurfaceCard(
            border: AppColors.gold,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                PrizeIcon(stage.prize, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(switch (stage.prize) {
                    StagePrize.floor when stage.runes == Ranked.top =>
                      'Você chegou ao topo da torre!',
                    StagePrize.floor => 'O andar ${ranked.floor} se abriu!',
                    final prize when prize.kept =>
                      '${prize.label}: guardado para quando os itens chegarem',
                    final prize => 'Prêmio da etapa: ${prize.label}',
                  }, style: text.labelLarge?.copyWith(color: AppColors.gold)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    // No topo não há outro andar para abrir.
    if (stage.prize != StagePrize.floor || stage.runes == Ranked.top) {
      return prize;
    }
    return _FloorOpening(
      after: RuneChange.durationOf(context, change),
      page: RankedPathPage(
        ranked,
        mode: duel.exercise,
        from: ranked.runes - change,
      ),
      child: prize,
    );
  }
}

/// Com as runas contadas, leva à torre para ver o andar se abrir. Voltar traz
/// de novo ao resultado.
class _FloorOpening extends StatefulWidget {
  const _FloorOpening({
    required this.after,
    required this.page,
    required this.child,
  });

  final Duration after;
  final Widget page;
  final Widget child;

  @override
  State<_FloorOpening> createState() => _FloorOpeningState();
}

class _FloorOpeningState extends State<_FloorOpening> {
  // Um respiro para ler o aviso antes.
  late final _timer = Timer(
    widget.after + const Duration(milliseconds: 1200),
    _show,
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  void _show() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => widget.page)),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Raios de luz na cor do resultado, atrás do título.
class _RaysPainter extends CustomPainter {
  const _RaysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width > size.height;
    final center = Offset(size.width * (wide ? 0.25 : 0.5), size.height * 0.16);
    final radius = size.longestSide * 0.75;
    final area = Rect.fromCircle(center: center, radius: radius);
    Shader light(double alpha) => RadialGradient(
      colors: [
        color.withValues(alpha: alpha),
        color.withValues(alpha: 0),
      ],
    ).createShader(area);
    canvas.drawRect(Offset.zero & size, Paint()..shader = light(0.26));
    final random = Random(7);
    final ray = Paint()..shader = light(0.13);
    for (var i = 0; i < 22; i++) {
      final angle = 2 * pi * (i + random.nextDouble() * 0.6) / 22;
      final half = 0.02 + random.nextDouble() * 0.045;
      canvas.drawPath(
        Path()..addPolygon([
          center,
          center + Offset.fromDirection(angle - half, radius),
          center + Offset.fromDirection(angle + half, radius),
        ], true),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.color != color;
}
