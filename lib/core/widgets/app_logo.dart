import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Símbolo do app: uma espada erguida cuja guarda é uma barra com anilhas.
class LogoMark extends StatelessWidget {
  const LogoMark({
    super.key,
    this.size = 64,
    this.color = AppColors.text,
    this.accent = AppColors.ice,
  });

  final double size;
  final Color color;
  final Color accent;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pump Arena',
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: LogoPainter(color: color, accent: accent),
    ),
  );
}

/// Símbolo e nome, um sobre o outro.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  /// Altura do símbolo.
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      LogoMark(size: size),
      SizedBox(height: size * 0.12),
      ExcludeSemantics(
        child: Text(
          'PUMP ARENA',
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: size * 0.48,
            letterSpacing: size * 0.012,
          ),
        ),
      ),
    ],
  );
}

class LogoPainter extends CustomPainter {
  const LogoPainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  static Path _shape(List<(double, double)> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  @override
  void paint(Canvas canvas, Size size) {
    // Desenhado em uma grade de 100 por 100.
    canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);
    final main = Paint()..color = color;
    final light = Paint()..color = accent;

    canvas
      // Lâmina em duas faces: a clara e a iluminada pelo portal.
      ..drawPath(_shape([(48.6, 2), (48.6, 58), (39, 58), (39, 20)]), main)
      ..drawPath(_shape([(51.4, 2), (61, 20), (61, 58), (51.4, 58)]), light)
      // Barra, com os cantos cortados como a lâmina.
      ..drawRect(const Rect.fromLTRB(9, 62, 91, 69), main);
    for (final side in [-1.0, 1.0]) {
      double x(double fromCenter) => 50 + side * fromCenter;
      canvas
        ..drawPath(
          _shape([(x(21), 49), (x(29), 46), (x(29), 85), (x(21), 82)]),
          main,
        )
        ..drawPath(
          _shape([(x(32), 54), (x(38), 56.5), (x(38), 74.5), (x(32), 77)]),
          main,
        );
    }
    canvas
      // Punho e pomo.
      ..drawPath(_shape([(45, 72), (55, 72), (55, 87), (45, 87)]), main)
      ..drawPath(_shape([(50, 89), (56, 94), (50, 99), (44, 94)]), light)
      ..restore();
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.color != color || old.accent != accent;
}
