import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Raio que separa os dois lados, em frações da área.
class BoltShape {
  const BoltShape(this.from, this.to, {this.swing = 0.05});

  /// Divide a área: deitada, esquerda e direita; em pé, cima e baixo.
  factory BoltShape.split(Size size) =>
      size.width >= size.height ? columns : rows;

  static const columns = BoltShape(Offset(0.6, -0.04), Offset(0.4, 1.04));
  static const rows = BoltShape(Offset(1.04, 0.63), Offset(-0.04, 0.37));

  final Offset from;
  final Offset to;

  /// Quanto o raio sai da linha reta.
  final double swing;

  /// Quanto já andou e para que lado, em cada quina.
  static const _bends = [
    (0.0, 0.0),
    (0.4, 1.0),
    (0.35, -1.0),
    (0.68, 1.0),
    (0.62, -1.0),
    (1.0, 0.0),
  ];

  static const _widths = [0.15, 0.8, 1.0, 1.0, 0.8, 0.15];

  (Offset, Offset) _ends(Size size) => (
    Offset(from.dx * size.width, from.dy * size.height),
    Offset(to.dx * size.width, to.dy * size.height),
  );

  static Offset _across(Offset along) =>
      Offset(-along.dy, along.dx) / along.distance;

  List<Offset> line(Size size) {
    final (a, b) = _ends(size);
    final along = b - a;
    final across = _across(along) * along.distance * swing;
    return [for (final (t, side) in _bends) a + along * t + across * side];
  }

  /// O raio cheio, mais fino nas pontas.
  Path body(Size size, double width) {
    final (a, b) = _ends(size);
    final across = _across(b - a) * (width / 2);
    final points = line(size);
    return Path()..addPolygon([
      for (final (i, p) in points.indexed) p + across * _widths[i],
      for (final (i, p) in points.indexed.toList().reversed)
        p - across * _widths[i],
    ], true);
  }

  /// O que fica de um lado do raio.
  Path side(Size size, {required bool first}) {
    final (a, b) = _ends(size);
    final away = _across(b - a) * (size.longestSide * (first ? 2 : -2));
    return Path()..addPolygon([
      ...line(size),
      b + (b - a),
      b + (b - a) + away,
      a - (b - a) + away,
      a - (b - a),
    ], true);
  }

  @override
  bool operator ==(Object other) =>
      other is BoltShape &&
      other.from == from &&
      other.to == to &&
      other.swing == swing;

  @override
  int get hashCode => Object.hash(from, to, swing);
}

/// Recorta um lado do raio.
class BoltClipper extends CustomClipper<Path> {
  const BoltClipper({required this.first, this.shape});

  final bool first;

  /// Nulo: o que divide a área.
  final BoltShape? shape;

  @override
  Path getClip(Size size) =>
      (shape ?? BoltShape.split(size)).side(size, first: first);

  @override
  bool shouldReclip(BoltClipper old) =>
      old.first != first || old.shape != shape;
}

class BoltPainter extends CustomPainter {
  const BoltPainter({this.shape, this.width = 9, this.progress = 1});

  /// Nulo: o que divide a área.
  final BoltShape? shape;
  final double width;

  /// Quanto do raio já caiu, de 0 a 1.
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final bolt = shape ?? BoltShape.split(size);
    final path = bolt.body(size, width);
    if (progress < 1) {
      final points = bolt.line(size);
      final along = (points.last - points.first) * progress;
      final across = Offset(-along.dy, along.dx) / along.distance;
      final far = across * size.longestSide;
      final start = points.first - along / progress * 0.1;
      final end = points.first + along;
      canvas.clipPath(
        Path()
          ..addPolygon([start + far, end + far, end - far, start - far], true),
      );
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2.4
          ..color = AppColors.ice.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.8),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.7
          ..strokeJoin = StrokeJoin.miter
          ..color = AppColors.ice,
      )
      ..drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(BoltPainter old) =>
      old.shape != shape || old.width != width || old.progress != progress;
}
