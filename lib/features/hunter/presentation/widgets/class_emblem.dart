import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/hunter_class.dart';

/// Símbolo da classe, no mesmo traço do logo.
class ClassEmblem extends StatelessWidget {
  const ClassEmblem({super.key, required this.hunterClass, this.size = 64});

  final HunterClass hunterClass;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _EmblemPainter(hunterClass),
  );
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.hunterClass);

  final HunterClass hunterClass;

  static Path _shape(List<(double, double)> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);
    final main = Paint()..color = AppColors.text;
    final light = Paint()..color = hunterClass.color;
    switch (hunterClass) {
      case HunterClass.warrior:
        // Duas espadas cruzadas.
        for (final side in [-1.0, 1.0]) {
          canvas
            ..save()
            ..translate(50, 50)
            ..rotate(side * pi / 4)
            ..drawPath(
              _shape([(-0.8, -58), (-0.8, 20), (-7, 20), (-7, -46)]),
              main,
            )
            ..drawPath(
              _shape([(0.8, -58), (7, -46), (7, 20), (0.8, 20)]),
              light,
            )
            ..drawPath(_shape([(-17, 23), (17, 23), (13, 30), (-13, 30)]), main)
            ..drawPath(_shape([(-4, 32), (4, 32), (4, 47), (-4, 47)]), main)
            ..restore();
        }
      case HunterClass.monk:
        // Colar de contas em volta do centro de energia.
        for (var i = 0; i < 12; i++) {
          final angle = i / 12 * 2 * pi - pi / 2;
          canvas.drawCircle(
            Offset(50 + 38 * cos(angle), 50 + 38 * sin(angle)),
            i % 3 == 0 ? 9 : 6.5,
            i % 3 == 0 ? light : main,
          );
        }
        canvas
          ..drawPath(_shape([(48.5, 26), (48.5, 74), (32, 50)]), main)
          ..drawPath(_shape([(51.5, 26), (68, 50), (51.5, 74)]), light);
      case HunterClass.barbarian:
        // Machado de duas lâminas.
        canvas
          ..drawPath(_shape([(46, 8), (54, 8), (54, 98), (46, 98)]), main)
          ..drawPath(
            Path()
              ..moveTo(43, 22)
              ..lineTo(18, 8)
              ..quadraticBezierTo(-2, 38, 18, 68)
              ..lineTo(43, 52)
              ..close(),
            main,
          )
          ..drawPath(
            Path()
              ..moveTo(57, 22)
              ..lineTo(82, 8)
              ..quadraticBezierTo(102, 38, 82, 68)
              ..lineTo(57, 52)
              ..close(),
            light,
          );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EmblemPainter old) => old.hunterClass != hunterClass;
}

/// Perfil da classe em cinco eixos.
class ClassRadar extends StatelessWidget {
  const ClassRadar({super.key, required this.hunterClass, this.progress = 1});

  final HunterClass hunterClass;

  /// 0 = recolhido, 1 = aberto.
  final double progress;

  static List<(String, double)> axes(Attributes a) => [
    ('Força', a.strength),
    ('Agilidade', a.agility),
    ('Foco', a.focus),
    ('Resistência', a.endurance),
    ('Vitalidade', a.vitality),
  ];

  @override
  Widget build(BuildContext context) => Semantics(
    label: [
      for (final (name, value) in axes(hunterClass.attributes))
        '$name ${(value * 100).round()}',
    ].join(', '),
    child: CustomPaint(
      size: const Size(300, 230),
      painter: _RadarPainter(
        hunterClass,
        progress,
        Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 14),
        MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      ),
    ),
  );
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter(this.hunterClass, this.progress, this.style, this.scaler);

  final HunterClass hunterClass;
  final double progress;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final axes = ClassRadar.axes(hunterClass.attributes);
    final center = Offset(size.width / 2, size.height / 2 + 10);
    const radius = 76.0;
    Offset at(int i, double r) {
      final angle = i / axes.length * 2 * pi - pi / 2;
      return center + Offset(cos(angle), sin(angle)) * r;
    }

    Path ring(double Function(int i) r) => Path()
      ..addPolygon([for (var i = 0; i < axes.length; i++) at(i, r(i))], true);
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.line;
    for (final step in [1 / 3, 2 / 3, 1.0]) {
      canvas.drawPath(ring((_) => radius * step), grid);
    }
    for (var i = 0; i < axes.length; i++) {
      canvas.drawLine(center, at(i, radius), grid);
    }

    final shape = ring((i) => radius * axes[i].$2 * progress);
    canvas
      ..drawPath(
        shape,
        Paint()..color = hunterClass.color.withValues(alpha: 0.3),
      )
      ..drawPath(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = hunterClass.color,
      );
    for (final (i, (name, value)) in axes.indexed) {
      canvas.drawCircle(
        at(i, radius * value * progress),
        4,
        Paint()..color = hunterClass.color,
      );
      final label = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final anchor = at(i, radius + 18);
      final side = (anchor.dx - center.dx) / radius;
      label
        ..paint(
          canvas,
          Offset(
            (anchor.dx - label.width * (0.5 - 0.5 * side.clamp(-1, 1))).clamp(
              0,
              size.width - label.width,
            ),
            anchor.dy - label.height * (i == 0 ? 0.9 : 0.5),
          ),
        )
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.progress != progress ||
      old.hunterClass != hunterClass ||
      old.scaler != scaler;
}
