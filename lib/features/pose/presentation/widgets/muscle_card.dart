import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/muscle.dart';

/// Músculo aceso em um corpo escuro.
class MuscleCard extends StatelessWidget {
  const MuscleCard(this.muscle, {super.key, this.color = AppColors.ice});

  final Muscle muscle;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      child: Column(
        children: [
          SizedBox(
            height: 104,
            width: double.infinity,
            child: ClipRect(
              child: CustomPaint(painter: _BodyPainter(muscle, color)),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              muscle.label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Corpo em uma grade de 100 por 210, com o eixo em x = 50.
class _BodyPainter extends CustomPainter {
  const _BodyPainter(this.muscle, this.color);

  final Muscle muscle;
  final Color color;

  static const _skin = Color(0xFF26304A);
  static const _shade = Color(0xFF1A2236);

  /// Faixa vertical que aparece no cartão.
  (double, double) get _view => switch (muscle) {
    Muscle.chest ||
    Muscle.triceps ||
    Muscle.shoulders ||
    Muscle.abs ||
    Muscle.obliques => (0, 104),
    Muscle.hipFlexors || Muscle.glutes || Muscle.thighs => (62, 166),
    Muscle.calves => (106, 210),
  };

  static Path _shape(List<Offset> points) {
    // Curva que passa pelo meio de cada lado: um contorno sem quinas.
    Offset middle(int i) => (points[i] + points[(i + 1) % points.length]) / 2;
    final path = Path()..moveTo(middle(0).dx, middle(0).dy);
    for (var i = 1; i <= points.length; i++) {
      final p = points[i % points.length];
      final m = middle(i % points.length);
      path.quadraticBezierTo(p.dx, p.dy, m.dx, m.dy);
    }
    return path..close();
  }

  static Offset _o(double x, double y) => Offset(x, y);

  static final _torso = _shape([
    _o(43, 20), _o(57, 20), _o(60, 27), _o(74, 30), _o(76, 44), //
    _o(69, 62), _o(66, 78), _o(70, 98), _o(60, 108), _o(40, 108),
    _o(30, 98), _o(34, 78), _o(31, 62), _o(24, 44), _o(26, 30), _o(40, 27),
  ]);

  // Partes do lado direito da figura; o esquerdo é o espelho.
  static final _upperArm = _shape([
    _o(70, 30), _o(80, 33), _o(85, 50), _o(85, 66), _o(76, 66), _o(72, 48), //
  ]);
  static final _forearm = _shape([
    _o(77, 62), _o(86, 62), _o(90, 78), _o(89, 96), _o(83, 97), _o(77, 78), //
  ]);
  static final _hand = _shape([
    _o(83, 93), _o(90, 93), _o(92, 104), _o(86, 110), _o(82, 103), //
  ]);
  static final _thigh = _shape([
    _o(51, 98),
    _o(69, 94),
    _o(73, 116),
    _o(69, 146),
    _o(57, 148),
    _o(51, 122),
  ]);
  static final _shin = _shape([
    _o(57, 142), _o(69, 142), _o(72, 162), _o(66, 194), _o(58, 194),
    _o(55, 164), //
  ]);
  static final _foot = _shape([
    _o(57, 190), _o(66, 190), _o(74, 203), _o(60, 206), _o(55, 202), //
  ]);

  List<Path> get _lit => switch (muscle) {
    Muscle.chest => [
      _shape([
        _o(51, 35), _o(66, 34), _o(73, 42), _o(67, 54), _o(55, 55),
        _o(51, 50), //
      ]),
    ],
    Muscle.shoulders => [
      _shape([
        _o(67, 29),
        _o(78, 30),
        _o(85, 41),
        _o(82, 50),
        _o(74, 45),
        _o(68, 37),
      ]),
    ],
    Muscle.triceps => [
      _shape([_o(75, 40), _o(82, 40), _o(86, 54), _o(82, 66), _o(76, 60)]),
    ],
    Muscle.abs => [
      for (final (y, w) in const [(56.0, 12.0), (68.0, 11.0), (80.0, 10.0)])
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(51, y, w, 10),
            const Radius.circular(3.5),
          ),
        ),
      _shape([_o(51, 92), _o(60, 92), _o(57, 102), _o(51, 106)]),
    ],
    Muscle.obliques => [
      _shape([_o(64, 58), _o(70, 57), _o(66, 78), _o(67, 94), _o(62, 88)]),
    ],
    Muscle.hipFlexors => [
      _shape([_o(53, 100), _o(66, 88), _o(70, 100), _o(66, 116), _o(56, 112)]),
    ],
    Muscle.thighs => [
      _shape([
        _o(54, 108), _o(68, 102), _o(71, 120), _o(67, 142), _o(58, 142),
        _o(54, 124), //
      ]),
    ],
    Muscle.glutes => [
      _shape([_o(51, 90), _o(64, 88), _o(71, 100), _o(65, 114), _o(51, 112)]),
    ],
    Muscle.calves => [
      _shape([
        _o(57, 146), _o(69, 146), _o(71, 162), _o(65, 176), _o(58, 174),
        _o(56, 160), //
      ]),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final (top, bottom) = _view;
    final scale = size.height / (bottom - top);
    canvas
      ..translate(size.width / 2 - 50 * scale, -top * scale)
      ..scale(scale);

    void both(void Function() draw) {
      draw();
      canvas
        ..save()
        ..translate(100, 0)
        ..scale(-1, 1);
      draw();
      canvas.restore();
    }

    final fill = Paint()..color = _skin;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = _shade;
    void part(Path path) => canvas
      ..drawPath(path, fill)
      ..drawPath(path, edge);

    both(() {
      part(_hand);
      part(_forearm);
      part(_upperArm);
      part(_foot);
      part(_shin);
      part(_thigh);
    });
    part(_torso);
    canvas
      ..drawRRect(
        RRect.fromLTRBR(45, 16, 55, 28, const Radius.circular(3)),
        fill,
      )
      ..drawOval(const Rect.fromLTRB(41.5, 0, 58.5, 21), fill);
    // Linhas do corpo: espinha de costas; peito e barriga de frente.
    if (muscle.back) {
      canvas.drawLine(_o(50, 28), _o(50, 90), edge);
      both(
        () => canvas.drawPath(
          Path()
            ..moveTo(53, 62)
            ..quadraticBezierTo(68, 60, 71, 44),
          edge,
        ),
      );
    } else {
      canvas.drawLine(_o(50, 34), _o(50, 98), edge);
      both(
        () => canvas.drawPath(
          Path()
            ..moveTo(50, 54)
            ..quadraticBezierTo(66, 58, 73, 43),
          edge,
        ),
      );
    }

    both(() {
      for (final path in _lit) {
        canvas
          ..drawPath(
            path,
            Paint()
              ..color = color.withValues(alpha: 0.5)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale),
          )
          ..drawPath(path, Paint()..color = color);
      }
    });
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.muscle != muscle || old.color != color;
}
