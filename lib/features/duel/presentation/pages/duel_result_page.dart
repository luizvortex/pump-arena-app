import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../ranked/domain/breath.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../../ranked/presentation/widgets/breath_clock.dart';
import '../../../ranked/presentation/widgets/prize_icon.dart';
import '../../domain/duel.dart';
import '../widgets/hex_avatar.dart';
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
                              _Rating(duel, result),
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
                                    child: _Rating(duel, result),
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
  const _Rating(this.duel, this.result);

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
    final color = change > 0
        ? AppColors.good
        : change < 0
        ? AppColors.danger
        : AppColors.muted;
    final runes = SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: MergeSemantics(
        child: Row(
          children: [
            GameIcon(GameSymbol.rune, size: 30, color: duel.exercise.color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Runas de ${duel.exercise.singular}',
                style: text.labelLarge,
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 1400),
              // Espera um pouco para a pessoa ver de onde saiu.
              curve: const Interval(0.3, 1, curve: Curves.easeOut),
              builder: (context, t, _) => Text(
                '${(ranked.runes - change * (1 - t)).round()}',
                style: text.displayLarge?.copyWith(fontSize: 36, height: 1.1),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                change > 0 ? '+$change' : '$change',
                style: text.labelLarge?.copyWith(fontSize: 18, color: color),
              ),
            ),
          ],
        ),
      ),
    );
    if (stage == null) return runes;
    return Column(
      children: [
        runes,
        const SizedBox(height: 10),
        SurfaceCard(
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
      ],
    );
  }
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
