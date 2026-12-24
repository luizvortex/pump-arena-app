import 'dart:math';

import 'package:flutter/material.dart';

import '../../../hunter/domain/avatar.dart';
import '../../../hunter/presentation/widgets/avatar_layers.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';

/// Rosto do Caçador em uma moldura de seis lados.
class HexAvatar extends StatelessWidget {
  const HexAvatar({
    super.key,
    required this.avatar,
    required this.color,
    this.size = 64,
  });

  final Avatar avatar;
  final Color color;

  /// Altura e largura do quadro.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // O nome ao lado já diz de quem é.
    child: CustomPaint(
      foregroundPainter: _FramePainter(color),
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
  );
}

/// Hexágono regular de pé, encostado em cima e embaixo.
Path _hexagon(Size size, [double inset = 0]) {
  final center = size.center(Offset.zero);
  final radius = size.shortestSide / 2 - inset;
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

class _FramePainter extends CustomPainter {
  const _FramePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = max(2.0, size.shortestSide * 0.05);
    canvas.drawPath(
      _hexagon(size, width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color;
}
