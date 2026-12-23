import 'dart:math';

import 'package:flutter/material.dart';

/// Portal parado: o cenário visto por uma fenda de borda irregular e
/// brilhante. Fechado, fica apagado e com um cadeado.
class PortalFrame extends StatelessWidget {
  const PortalFrame({
    super.key,
    required this.scene,
    required this.color,
    required this.open,
    required this.seed,
  });

  static const _size = Size(168, 252);

  /// Arquivo em assets/game/scenes.
  final String scene;
  final Color color;
  final bool open;

  /// Muda o contorno de um portal para outro.
  final int seed;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: _size,
    child: CustomPaint(
      foregroundPainter: _RimPainter(color: color, open: open, seed: seed),
      child: ClipPath(
        clipper: _RimClipper(seed),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/game/scenes/$scene', fit: BoxFit.cover),
            ColoredBox(color: Color(open ? 0x33000000 : 0xCC05060F)),
            if (!open)
              const Icon(Icons.lock_rounded, color: Colors.white60, size: 36),
          ],
        ),
      ),
    ),
  );
}

/// Oval com pequenas ondulações, dentro de uma folga para o brilho.
Path _rim(Size size, int seed) {
  final path = Path();
  const steps = 90;
  for (var i = 0; i < steps; i++) {
    final a = 2 * pi * i / steps;
    final wobble =
        1 + 0.025 * sin(3 * a + seed) + 0.018 * sin(7 * a + 2 * seed);
    final x = size.width / 2 + cos(a) * (size.width / 2 - 18) * wobble;
    final y = size.height / 2 + sin(a) * (size.height / 2 - 18) * wobble;
    i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  return path..close();
}

class _RimClipper extends CustomClipper<Path> {
  const _RimClipper(this.seed);

  final int seed;

  @override
  Path getClip(Size size) => _rim(size, seed);

  @override
  bool shouldReclip(_RimClipper old) => old.seed != seed;
}

class _RimPainter extends CustomPainter {
  const _RimPainter({
    required this.color,
    required this.open,
    required this.seed,
  });

  final Color color;
  final bool open;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _rim(size, seed);
    Paint stroke(double width, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;

    if (!open) {
      canvas.drawPath(path, stroke(3, Colors.white30));
      return;
    }
    canvas
      ..drawPath(
        path,
        stroke(14, color.withValues(alpha: 0.7))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..drawPath(path, stroke(5, color))
      ..drawPath(path, stroke(2.2, Color.lerp(color, Colors.white, 0.8)!));
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.color != color || old.open != open || old.seed != seed;
}
