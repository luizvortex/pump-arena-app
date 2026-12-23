import 'dart:math';

import 'package:flutter/material.dart';

/// A torre do outro mundo, desenhada em silhueta até chegar a arte final.
class TowerScene extends StatelessWidget {
  const TowerScene({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: _TowerPainter()),
  );
}

class _TowerPainter extends CustomPainter {
  const _TowerPainter();

  static const _ice = Color(0xFF3FD8FF);

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    final sky = Offset.zero & size;
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF050914), Color(0xFF0B2A44), Color(0xFF1C6C8E)],
          stops: [0, 0.45, 0.78],
        ).createShader(sky),
    );
    final random = Random(9);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * w, random.nextDouble() * h * 0.5),
        0.5 + random.nextDouble() * 1.2,
        Paint()..color = Colors.white.withValues(alpha: random.nextDouble()),
      );
    }

    // Lua atrás do topo da torre.
    final moon = Offset(w * 0.5, h * 0.3);
    final radius = w * 0.34;
    canvas
      ..drawCircle(
        moon,
        radius * 1.5,
        Paint()
          ..shader = RadialGradient(
            colors: [_ice.withValues(alpha: 0.5), _ice.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: moon, radius: radius * 1.5)),
      )
      ..drawCircle(moon, radius, Paint()..color = const Color(0xFFBDEFFF));

    // Montanhas em três planos.
    for (final (base, tall, color) in [
      (0.62, 0.12, const Color(0xFF14506E)),
      (0.68, 0.10, const Color(0xFF0C324B)),
      (0.76, 0.08, const Color(0xFF071C2E)),
    ]) {
      final ridge = Path()..moveTo(0, h);
      // Passos desiguais, para não virar um serrote.
      for (var x = -0.1, up = true; x < 1.15; up = !up) {
        final peak =
            tall *
            (up
                ? 0.6 + random.nextDouble() * 0.6
                : 0.1 + random.nextDouble() * 0.3);
        ridge.lineTo(w * x, h * (base - peak));
        x += 0.05 + random.nextDouble() * 0.1;
      }
      canvas.drawPath(
        ridge
          ..lineTo(w, h)
          ..close(),
        Paint()..color = color,
      );
    }

    _tower(canvas, w, h);

    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x0007090F), Color(0xFF07090F)],
          stops: [0.66, 0.96],
        ).createShader(sky),
    );
  }

  void _tower(Canvas canvas, double w, double h) {
    const dark = Color(0xFF040810);
    const rim = Color(0xFF2B7FA3);
    const floors = 13;
    final x = w * 0.5;
    final top = h * 0.17;
    final base = h * 0.84;
    double half(double t) => w * (0.045 + 0.15 * pow(t, 1.5));

    for (var i = 0; i < floors; i++) {
      final t0 = i / floors;
      final t1 = (i + 1) / floors;
      final y0 = top + (base - top) * t0;
      final y1 = top + (base - top) * t1;
      final a = half(t0);
      final b = half(t1);
      canvas
        ..drawPath(
          Path()
            ..moveTo(x - a, y0)
            ..lineTo(x + a, y0)
            ..lineTo(x + b * 0.94, y1)
            ..lineTo(x - b * 0.94, y1)
            ..close(),
          Paint()..color = dark,
        )
        // Beiral de cada andar, com a luz da lua à direita.
        ..drawPath(
          Path()
            ..moveTo(x - b * 1.2, y1)
            ..lineTo(x - b * 1.32, y1 - 7)
            ..lineTo(x - b * 0.9, y1 - 4)
            ..lineTo(x + b * 0.9, y1 - 4)
            ..lineTo(x + b * 1.32, y1 - 7)
            ..lineTo(x + b * 1.2, y1)
            ..close(),
          Paint()..color = dark,
        )
        ..drawPath(
          Path()
            ..moveTo(x + b * 0.4, y1 - 4)
            ..lineTo(x + b * 0.9, y1 - 4)
            ..lineTo(x + b * 1.32, y1 - 7),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = rim,
        );
      final windows = 1 + (i * 0.34).floor();
      for (var n = 0; n < windows; n++) {
        final wx = x + (n - (windows - 1) / 2) * b * 0.42;
        final light = Rect.fromCenter(
          center: Offset(wx, (y0 + y1) / 2 - 2),
          width: 3 + i * 0.25,
          height: (y1 - y0) * 0.34,
        );
        canvas
          ..drawRect(
            light.inflate(4),
            Paint()
              ..color = _ice.withValues(alpha: 0.4)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          )
          ..drawRect(light, Paint()..color = const Color(0xFFC9F4FF));
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(x, top - h * 0.075)
        ..lineTo(x + half(0) * 1.35, top + 2)
        ..lineTo(x - half(0) * 1.35, top + 2)
        ..close(),
      Paint()..color = dark,
    );
  }

  @override
  bool shouldRepaint(_TowerPainter old) => false;
}
