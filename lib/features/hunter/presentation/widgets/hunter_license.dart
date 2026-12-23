import 'package:flutter/material.dart';

import '../../domain/hunter.dart';

/// Licença do Caçador, com o rank carimbado.
class HunterLicense extends StatelessWidget {
  const HunterLicense({super.key, required this.hunter, this.stamped = false});

  final Hunter hunter;

  /// Anima o carimbo do rank ao aparecer.
  final bool stamped;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final animate = stamped && !MediaQuery.disableAnimationsOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: animate ? 0 : 1, end: 1),
          duration: const Duration(milliseconds: 1500),
          builder: (_, t, _) => SizedBox(
            width: 170,
            height: 170,
            child: CustomPaint(
              painter: _StampPainter(theme.colorScheme.secondary, t),
              child: Center(
                child: Opacity(
                  opacity: const Interval(0.35, 0.5).transform(t),
                  child: Transform.scale(
                    scale:
                        1 +
                        3 *
                            (1 -
                                const Interval(
                                  0.35,
                                  0.6,
                                  curve: Curves.easeInCubic,
                                ).transform(t)),
                    child: Text(
                      'E',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 92,
                        height: 1,
                        letterSpacing: 0,
                        shadows: [
                          Shadow(
                            color: theme.colorScheme.secondary,
                            blurRadius: 24,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          hunter.name.toUpperCase(),
          textAlign: TextAlign.center,
          style: theme.textTheme.displayLarge?.copyWith(fontSize: 28),
        ),
        const SizedBox(height: 18),
        for (final (label, value) in [
          ('Rank', 'E'),
          ('Ponto de partida', hunter.experience.label),
          ('Ritmo', '${hunter.daysPerWeek} dias por semana'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.labelLarge?.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Losango de luz, com uma onda quando o carimbo bate.
class _StampPainter extends CustomPainter {
  const _StampPainter(this.color, this.t);

  final Color color;
  final double t;

  static Path _diamond(Offset c, double r) => Path()
    ..moveTo(c.dx, c.dy - r)
    ..lineTo(c.dx + r, c.dy)
    ..lineTo(c.dx, c.dy + r)
    ..lineTo(c.dx - r, c.dy)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final draw = const Interval(0, 0.4, curve: Curves.easeInOut).transform(t);
    final wave = const Interval(0.6, 1, curve: Curves.easeOut).transform(t);
    Paint line(double width, double alpha) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color.withValues(alpha: alpha);

    canvas.drawPath(
      _diamond(center, radius),
      Paint()..color = const Color(0xFF0A2036).withValues(alpha: 0.9 * draw),
    );
    for (final (r, width) in [(radius, 3.0), (radius - 9, 1.2)]) {
      final metric = _diamond(center, r).computeMetrics().first;
      final edge = metric.extractPath(0, metric.length * draw);
      canvas
        ..drawPath(
          edge,
          line(width * 3, 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        )
        ..drawPath(edge, line(width, 1));
    }
    if (wave > 0 && wave < 1) {
      canvas.drawPath(
        _diamond(center, radius * (1 + 1.6 * wave)),
        line(6 * (1 - wave), 1 - wave),
      );
    }
  }

  @override
  bool shouldRepaint(_StampPainter old) => old.t != t || old.color != color;
}
