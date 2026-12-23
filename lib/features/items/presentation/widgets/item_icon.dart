import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/item.dart';

/// Desenho provisório de cada tipo de item, até existir a arte.
class ItemIcon extends StatelessWidget {
  const ItemIcon(this.slot, {super.key, this.size = 38, this.color});

  final ItemSlot slot;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ItemPainter(slot, color ?? AppColors.text),
  );
}

class _ItemPainter extends CustomPainter {
  const _ItemPainter(this.slot, this.color);

  final ItemSlot slot;
  final Color color;

  static Path _line(List<(double, double)> points, {bool close = false}) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], close);

  /// Em uma grade de 24 por 24.
  static List<Path> _paths(ItemSlot slot) => switch (slot) {
    ItemSlot.weapon => [
      _line([(20, 4), (19, 9), (10, 18), (6, 14), (15, 5)], close: true),
      _line([(20, 4), (9, 15)]),
      _line([(4, 13), (11, 20)]),
      _line([(7, 17), (3, 21)]),
    ],
    ItemSlot.helmet => [
      Path()
        ..moveTo(4, 20)
        ..lineTo(4, 13)
        ..arcToPoint(const Offset(20, 13), radius: const Radius.circular(8))
        ..lineTo(20, 20)
        ..lineTo(15, 20)
        ..lineTo(15, 14)
        ..lineTo(9, 14)
        ..lineTo(9, 20)
        ..close(),
      _line([(12, 5), (12, 10)]),
    ],
    ItemSlot.armor => [
      Path()
        ..moveTo(8, 3)
        ..lineTo(3, 6)
        ..lineTo(5, 12)
        ..lineTo(7, 11)
        ..lineTo(7, 21)
        ..lineTo(17, 21)
        ..lineTo(17, 11)
        ..lineTo(19, 12)
        ..lineTo(21, 6)
        ..lineTo(16, 3)
        ..quadraticBezierTo(12, 8, 8, 3)
        ..close(),
    ],
    ItemSlot.gloves => [
      Path()
        ..moveTo(7, 16)
        ..lineTo(3, 11)
        ..quadraticBezierTo(4, 9, 6, 10)
        ..lineTo(8, 12)
        ..lineTo(8, 5)
        ..quadraticBezierTo(8, 3, 10, 3)
        ..lineTo(17, 3)
        ..quadraticBezierTo(19, 3, 19, 5)
        ..lineTo(19, 12)
        ..lineTo(17, 16)
        ..close(),
      _line([(7, 16), (7, 21), (17, 21), (17, 16)]),
      _line([(11.7, 4), (11.7, 9)]),
      _line([(15.3, 4), (15.3, 9)]),
    ],
    ItemSlot.boots => [
      _line([
        (7, 3),
        (13, 3),
        (13, 12),
        (20, 16),
        (20, 21),
        (7, 21),
      ], close: true),
      _line([(7, 17.5), (13, 17.5)]),
    ],
    ItemSlot.ring => [
      Path()..addOval(const Rect.fromLTRB(6, 9, 18, 21)),
      _line([(9, 3), (15, 3), (17, 6), (12, 9), (7, 6)], close: true),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final path in _paths(slot)) {
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_ItemPainter old) =>
      old.slot != slot || old.color != color;
}
