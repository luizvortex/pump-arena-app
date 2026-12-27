import 'dart:math';

import 'package:flutter/material.dart';

/// Raios de luz na cor do resultado, atrás do título.
class ResultRays extends CustomPainter {
  const ResultRays(this.color);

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
  bool shouldRepaint(ResultRays old) => old.color != color;
}
