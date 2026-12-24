import 'dart:math';

import 'package:flutter/material.dart';

import '../../../hunter/domain/avatar.dart';
import '../../../hunter/presentation/widgets/avatar_layers.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';

/// Rosto do Caçador em um hexágono com a cor de quem é.
class HexAvatar extends StatelessWidget {
  const HexAvatar({
    super.key,
    required this.avatar,
    required this.color,
    this.size = 72,
  });

  final Avatar avatar;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        foregroundPainter: _HexBorder(color),
        child: ClipPath(
          clipper: const _HexClipper(),
          child: AvatarView(
            avatar: avatar,
            size: size,
            accent: color,
            radius: 0,
            zoom: AvatarLayers.closeUp,
          ),
        ),
      ),
    ),
  );
}

/// Hexágono de pé que cabe em [size], com folga para a borda.
Path _hexagon(Size size) {
  final center = size.center(Offset.zero);
  final radius = size.shortestSide * 0.48;
  return Path()..addPolygon([
    for (var i = 0; i < 6; i++)
      center + Offset.fromDirection(-pi / 2 + i * pi / 3, radius),
  ], true);
}

class _HexClipper extends CustomClipper<Path> {
  const _HexClipper();

  @override
  Path getClip(Size size) => _hexagon(size);

  @override
  bool shouldReclip(_HexClipper old) => false;
}

class _HexBorder extends CustomPainter {
  const _HexBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _hexagon(size);
    final width = size.shortestSide * 0.035;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        path,
        stroke
          ..strokeWidth = width * 2.4
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.6),
      )
      ..drawPath(
        path,
        stroke
          ..strokeWidth = width
          ..color = color
          ..maskFilter = null,
      );
  }

  @override
  bool shouldRepaint(_HexBorder old) => old.color != color;
}
