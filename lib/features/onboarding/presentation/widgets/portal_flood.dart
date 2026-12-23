import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Luz do portal que nasce no selo e cobre a tela enquanto ele é segurado.
/// É translúcida: a cena e as falas continuam visíveis por baixo.
class PortalFlood extends StatelessWidget {
  const PortalFlood({super.key, required this.progress, required this.source});

  final Animation<double> progress;

  /// Chave do selo, de onde a luz parte.
  final GlobalKey source;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _FloodPainter(progress, () {
        final seal = source.currentContext?.findRenderObject() as RenderBox?;
        final self = context.findRenderObject() as RenderBox?;
        if (seal == null || self == null || !seal.hasSize) return null;
        final corner = seal.localToGlobal(Offset.zero);
        return self.globalToLocal(corner) & seal.size;
      }),
      child: const SizedBox.expand(),
    ),
  );
}

class _FloodPainter extends CustomPainter {
  _FloodPainter(this.progress, this.seal) : super(repaint: progress);

  final Animation<double> progress;
  final Rect? Function() seal;

  @override
  void paint(Canvas canvas, Size size) {
    final value = progress.value;
    final from = seal();
    if (value == 0 || from == null) return;

    final center = from.center;
    final start = from.shortestSide / 2;
    final reach = Offset(
      max(center.dx, size.width - center.dx),
      max(center.dy, size.height - center.dy),
    ).distance;
    const wave = 9.0;
    final radius = start + (reach + wave * 2 - start) * value;

    // A borda ondula, como a superfície do portal.
    final edge = Path();
    const points = 180;
    for (var i = 0; i <= points; i++) {
      final angle = 2 * pi * i / points;
      final ripple =
          sin(angle * 9 + value * 14) * 0.6 + sin(angle * 5 - value * 20) * 0.4;
      final p =
          center +
          Offset.fromDirection(
            angle,
            radius + ripple * wave * min(1, value * 5),
          );
      i == 0 ? edge.moveTo(p.dx, p.dy) : edge.lineTo(p.dx, p.dy);
    }
    edge.close();

    // O selo fica de fora, para o anel continuar nítido.
    final flood = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(edge, Offset.zero)
      ..addOval(Rect.fromCircle(center: center, radius: start));
    final light = Rect.fromCircle(center: center, radius: radius + wave);
    canvas
      ..drawPath(
        flood,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.ice.withValues(alpha: 0.42),
              AppColors.ice.withValues(alpha: 0.5),
              AppColors.ice.withValues(alpha: 0.66),
            ],
            stops: const [0, 0.7, 1],
          ).createShader(light),
      )
      ..drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..color = AppColors.ice.withValues(alpha: 0.35),
      )
      ..drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: 0.85),
      );
  }

  @override
  bool shouldRepaint(_FloodPainter old) => old.progress != progress;
}
