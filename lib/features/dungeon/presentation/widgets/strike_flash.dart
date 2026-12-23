import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/dungeon_run.dart';

/// Golpe do inimigo sobre a tela: bordas vermelhas, linhas de impacto e o
/// dano sofrido. É lido de longe e some em um instante.
class StrikeFlash extends StatelessWidget {
  const StrikeFlash({super.key, required this.strikes});

  final List<double> strikes;

  @override
  Widget build(BuildContext context) {
    if (strikes.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        // Cada golpe novo recomeça a animação.
        key: ValueKey(strikes.length),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        builder: (context, t, _) => t >= 1
            ? const SizedBox.shrink()
            : CustomPaint(
                painter: _ImpactPainter(t, seed: strikes.length),
                child: Center(
                  child: Opacity(
                    opacity: min(1, 2.4 * (1 - t)),
                    child: Transform.scale(
                      scale: 1 + 0.7 * pow(1 - min(1, t * 5), 2),
                      child: Text(
                        '-${formatDecimal(strikes.last)}',
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              fontSize: 96,
                              color: AppColors.danger,
                              shadows: const [
                                Shadow(color: Colors.black, blurRadius: 18),
                              ],
                            ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// A queda do Caçador, antes do resultado.
class HunterFall extends StatelessWidget {
  const HunterFall({super.key});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: DungeonRun.fallenTime * 0.6,
    curve: Curves.easeOutCubic,
    builder: (context, t, _) => ColoredBox(
      color: Color.lerp(const Color(0x33B3261B), const Color(0xF007090F), t)!,
      child: Center(
        child: Opacity(
          opacity: t,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: FittedBox(
              child: Text(
                'VOCÊ CAIU',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 64,
                  color: AppColors.danger,
                  letterSpacing: 2 + 10 * (1 - t),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ImpactPainter extends CustomPainter {
  const _ImpactPainter(this.t, {required this.seed});

  final double t;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = pow(1 - t, 2).toDouble();
    final center = size.center(Offset.zero);
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          stops: const [0.35, 1],
          colors: [
            const Color(0x00E5261A),
            const Color(0xFFE5261A).withValues(alpha: 0.85 * fade),
          ],
        ).createShader(area),
    );

    // Linhas de foco de manhwa, da borda para o centro.
    final random = Random(seed);
    final reach = size.longestSide * 0.75;
    final paint = Paint()
      ..color = const Color(0xFFFFE3DF).withValues(alpha: 0.75 * fade);
    const count = 34;
    for (var i = 0; i < count; i++) {
      final angle = 2 * pi * (i + random.nextDouble() * 0.8) / count;
      final inner = size.shortestSide * (0.42 + 0.3 * random.nextDouble() + t);
      final half = 0.006 + 0.012 * random.nextDouble();
      canvas.drawPath(
        Path()..addPolygon([
          center + Offset.fromDirection(angle, inner),
          center + Offset.fromDirection(angle - half, reach),
          center + Offset.fromDirection(angle + half, reach),
        ], true),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ImpactPainter old) => old.t != t || old.seed != seed;
}
