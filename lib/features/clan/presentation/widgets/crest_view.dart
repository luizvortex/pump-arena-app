import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/crest.dart';
import 'crest_symbols.dart';

/// O brasão do clã desenhado como peça de metal, de 28 a 260 pontos.
class CrestView extends StatelessWidget {
  const CrestView(this.crest, {super.key, this.size = 64});

  final Crest crest;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: crest.description,
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _CrestPainter(crest),
      ),
    ),
  );
}

/// Contorno do escudo e onde o símbolo cabe nele.
class _Shield {
  _Shield(this.outline, {this.center = 57, this.symbol = 0.6});

  final Path outline;
  final double center;
  final double symbol;

  /// Onde passam o contorno e a direção para fora, a [distance] do alto.
  /// Negativo conta para a esquerda.
  late final _metric = outline.computeMetrics().single;
  double get length => _metric.length;

  (Offset, Offset) at(double distance) {
    final t = _metric.getTangentForOffset(distance % length)!;
    return (t.position, Offset(t.vector.dy, -t.vector.dx));
  }
}

/// Tudo em uma grade de 120 por 120.
class _CrestPainter extends CustomPainter {
  const _CrestPainter(this.crest);

  final Crest crest;

  static const _night = Color(0xFF05070C);
  static const _box = Rect.fromLTWH(0, 0, 120, 120);

  static final _shields = <CrestShape, _Shield>{};

  static _Shield _shield(CrestShape shape) =>
      _shields[shape] ??= switch (shape) {
        CrestShape.heater => _Shield(
          _mirrored(const Offset(60, 17), const [
            [76, 17, 90, 15, 102, 12],
            [102, 52],
            [102, 82, 82, 99, 60, 111],
          ]),
          center: 55,
        ),
        CrestShape.round => _Shield(
          _mirrored(const Offset(60, 14), const [
            [86, 14, 107, 35, 107, 61],
            [107, 87, 86, 108, 60, 108],
          ]),
          center: 61,
          symbol: 0.62,
        ),
        CrestShape.scalloped => _Shield(
          _mirrored(const Offset(60, 13), const [
            [68, 22, 84, 23, 102, 12],
            [96, 30, 104, 42, 102, 60],
            [100, 84, 80, 98, 60, 111],
          ]),
          center: 59,
        ),
        CrestShape.kite => _Shield(
          _mirrored(const Offset(60, 12), const [
            [88, 12, 103, 28, 103, 47],
            [103, 72, 80, 94, 60, 113],
          ]),
          center: 54,
          symbol: 0.6,
        ),
        CrestShape.hexagon => _Shield(
          _mirrored(const Offset(60, 11), const [
            [103, 35],
            [103, 86],
            [60, 110],
          ]),
          center: 60.5,
          symbol: 0.62,
        ),
        CrestShape.iberian => _Shield(
          _mirrored(const Offset(60, 13), const [
            [101, 13],
            [101, 68],
            [101, 95, 82, 109, 60, 109],
          ]),
          center: 58,
          symbol: 0.64,
        ),
        CrestShape.blade => _Shield(
          _mirrored(const Offset(60, 18), const [
            [79, 24],
            [102, 11],
            [105, 46],
            [92, 85],
            [60, 113],
          ]),
          center: 60,
          symbol: 0.6,
        ),
        CrestShape.banner => _Shield(
          _mirrored(const Offset(60, 13), const [
            [101, 13],
            [101, 110],
            [60, 95],
          ]),
          center: 53,
          symbol: 0.62,
        ),
      };

  /// Fecha o lado direito, que desce do alto, com o seu reflexo.
  static Path _mirrored(Offset top, List<List<double>> half) {
    final path = Path()..moveTo(top.dx, top.dy);
    final from = [
      [top.dx, top.dy],
    ];
    for (final s in half) {
      if (s.length == 2) {
        path.lineTo(s[0], s[1]);
      } else {
        path.cubicTo(s[0], s[1], s[2], s[3], s[4], s[5]);
      }
      from.add(s.sublist(s.length - 2));
    }
    for (var i = half.length - 1; i >= 0; i--) {
      final s = half[i];
      final [x, y] = from[i];
      if (s.length == 2) {
        path.lineTo(120 - x, y);
      } else {
        path.cubicTo(120 - s[2], s[3], 120 - s[0], s[1], 120 - x, y);
      }
    }
    return path..close();
  }

  /// Claro, meio e escuro do metal da moldura.
  (Color, Color, Color) get _metal => switch (crest.frame) {
    CrestFrame.steel => (
      const Color(0xFFF6F9FF),
      const Color(0xFF8C98B0),
      const Color(0xFF3B4459),
    ),
    CrestFrame.gold => (
      const Color(0xFFFFF4BF),
      const Color(0xFFE3A72F),
      const Color(0xFF7B4A12),
    ),
    CrestFrame.ice => (
      const Color(0xFFE6FBFF),
      const Color(0xFF3C9CCB),
      const Color(0xFF123B60),
    ),
    CrestFrame.thorns => (
      const Color(0xFF9AA3B8),
      const Color(0xFF434A5E),
      const Color(0xFF171B27),
    ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    // Os espinhos saem para fora: o escudo cede lugar a eles.
    if (crest.frame == CrestFrame.thorns) {
      canvas
        ..translate(60, 60)
        ..scale(0.92)
        ..translate(-60, -61);
    }
    // Um ponto da tela, nesta grade: engrossa os traços quando é pequeno.
    final point = 120 / size.width;
    final small = size.width < 48;
    final shield = _shield(crest.shape);

    // Sombra no chão.
    canvas.drawPath(
      shield.outline.shift(const Offset(0, 4)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas
      ..save()
      ..clipPath(shield.outline);
    _field(canvas, shield, small);
    canvas.restore();
    _frame(canvas, shield, small, point);
    _symbol(canvas, shield, small, point);
    _ornaments(canvas, shield, small, point);
  }

  void _field(Canvas canvas, _Shield shield, bool small) {
    final a = Color(crest.colorA.argb);
    final b = Color(crest.colorB.argb);
    canvas.drawRect(_box, Paint()..color = a);

    final cy = shield.center;
    final second = Path();
    void poly(List<Offset> points) => second.addPolygon(points, true);
    switch (crest.field) {
      case CrestField.plain:
        break;
      case CrestField.pale:
        second.addRect(const Rect.fromLTRB(60, 0, 120, 120));
      case CrestField.fess:
        second.addRect(Rect.fromLTRB(0, cy, 120, 120));
      case CrestField.bend:
        poly([
          Offset(-10, cy - 88),
          Offset(130, cy + 52),
          Offset(130, cy + 88),
          Offset(-10, cy - 52),
        ]);
      case CrestField.chevron:
        poly([
          Offset(60, cy - 20),
          Offset(130, cy + 44),
          Offset(130, cy + 82),
          Offset(60, cy + 18),
          Offset(-10, cy + 82),
          Offset(-10, cy + 44),
        ]);
      case CrestField.quarterly:
        second
          ..addRect(Rect.fromLTRB(60, 0, 120, cy))
          ..addRect(Rect.fromLTRB(0, cy, 60, 120));
      case CrestField.bolt:
        poly([
          const Offset(94, -4),
          Offset(50, cy - 8),
          Offset(70, cy - 2),
          const Offset(26, 124),
          const Offset(124, 124),
          const Offset(124, -4),
        ]);
      case CrestField.rays:
        for (var i = 0; i < 8; i++) {
          final start = (i * 45 - 101.25) * math.pi / 180;
          poly([
            Offset(60, cy),
            Offset(60, cy) + Offset.fromDirection(start, 110),
            Offset(60, cy) + Offset.fromDirection(start + math.pi / 8, 110),
          ]);
        }
    }
    canvas.drawPath(second, Paint()..color = b);
    // A segunda cor é uma chapa por cima da primeira: borda clara e escura.
    if (!small) {
      final cut = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas
        ..drawPath(
          second.shift(const Offset(0.7, 0.9)),
          cut..color = Colors.black.withValues(alpha: 0.32),
        )
        ..drawPath(
          second.shift(const Offset(-0.4, -0.5)),
          cut..color = Colors.white.withValues(alpha: 0.26),
        );
    }

    // Escudo abaulado: luz no alto à esquerda, sombra embaixo.
    canvas
      ..drawRect(
        _box,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.55),
            radius: 1.05,
            colors: [
              Colors.white.withValues(alpha: 0.34),
              Colors.white.withValues(alpha: 0.04),
              _night.withValues(alpha: 0.5),
            ],
            stops: const [0, 0.42, 1],
          ).createShader(_box),
      )
      // Reflexo em faixa, como metal polido.
      ..drawPath(
        Path()..addPolygon(const [
          Offset(-4, 74),
          Offset(70, 0),
          Offset(92, 0),
          Offset(-4, 96),
        ], true),
        Paint()..color = Colors.white.withValues(alpha: 0.07),
      )
      // A moldura faz sombra no campo.
      ..drawPath(
        shield.outline.shift(const Offset(0, 1.5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = small ? 12 : 17
          ..color = _night.withValues(alpha: 0.62)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
  }

  Paint _bevel(double width, {bool inverted = false}) {
    final (light, mid, dark) = _metal;
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.miter
      ..strokeWidth = width
      ..shader = LinearGradient(
        begin: inverted ? Alignment.bottomRight : Alignment.topLeft,
        end: inverted ? Alignment.topLeft : Alignment.bottomRight,
        colors: [light, mid, dark],
        stops: const [0.1, 0.5, 0.9],
      ).createShader(_box);
  }

  void _frame(Canvas canvas, _Shield shield, bool small, double point) {
    final width = small ? 9.0 : 8.4;
    final (light, _, _) = _metal;
    canvas
      ..drawPath(
        shield.outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.miter
          ..strokeWidth = width + math.max(3, point * 0.9)
          ..color = _night,
      )
      // Duas faces com a luz trocada: a borda parece chanfrada.
      ..drawPath(shield.outline, _bevel(width))
      ..drawPath(shield.outline, _bevel(width * 0.5, inverted: true));
    if (small) return;
    if (crest.frame == CrestFrame.ice) {
      // Veio de gelo aceso no meio do metal.
      canvas
        ..drawPath(
          shield.outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = AppColors.ice.withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
        )
        ..drawPath(
          shield.outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = const Color(0xFFD9F8FF),
        );
    } else {
      canvas.drawPath(
        shield.outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = light.withValues(alpha: 0.75),
      );
    }
  }

  /// Peça solta de metal ou cristal: contorno, corpo, metade na sombra.
  void _piece(
    Canvas canvas,
    Path path,
    Path shade,
    (Color, Color, Color) tones,
    double point,
  ) {
    final (light, mid, dark) = tones;
    final bounds = path.getBounds();
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = math.max(3, point * 1.2)
          ..color = _night,
      )
      ..drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, mid],
          ).createShader(bounds),
      )
      ..drawPath(shade, Paint()..color = dark.withValues(alpha: 0.75));
  }

  /// Ponta que nasce no contorno, a [distance] do alto.
  void _spike(
    Canvas canvas,
    _Shield shield,
    double distance, {
    required double length,
    required double width,
    required (Color, Color, Color) tones,
    required double point,
    double lean = 0,
  }) {
    final (base, out) = shield.at(distance);
    final along = Offset(-out.dy, out.dx);
    final root = base - out * 2.5;
    final tip = base + out * length + along * lean;
    final a = root - along * (width / 2);
    final b = root + along * (width / 2);
    // O lado mais para a direita e para baixo fica na sombra.
    final darkSide = along.dx + along.dy > 0 ? b : a;
    _piece(
      canvas,
      Path()..addPolygon([a, tip, b], true),
      Path()..addPolygon([root, tip, darkSide], true),
      tones,
      point,
    );
  }

  void _ornaments(Canvas canvas, _Shield shield, bool small, double point) {
    final (top, _) = shield.at(0);
    final (bottom, _) = shield.at(shield.length / 2);
    switch (crest.frame) {
      case CrestFrame.steel:
        if (small) return;
        for (var i = 0; i < 10; i++) {
          final (at, _) = shield.at((i + 0.5) * shield.length / 10);
          canvas
            ..drawCircle(at, 3.3, Paint()..color = _night)
            ..drawCircle(
              at,
              2.6,
              Paint()
                ..shader = RadialGradient(
                  center: const Alignment(-0.4, -0.5),
                  colors: [_metal.$1, _metal.$2, _metal.$3],
                ).createShader(Rect.fromCircle(center: at, radius: 2.6)),
            );
        }
      case CrestFrame.gold:
        // Florão no alto, com pedra, e uma pedra na ponta de baixo.
        final x = top.dx, y = top.dy;
        for (final side in const [-1.0, 1.0]) {
          final leaf = Path()
            ..moveTo(x, y + 4)
            ..cubicTo(
              x + side * 8,
              y + 6,
              x + side * 17,
              y + 4,
              x + side * 19,
              y - 8,
            )
            ..cubicTo(x + side * 14, y - 2, x + side * 9, y - 3, x, y - 5)
            ..close();
          _piece(
            canvas,
            leaf,
            Path()
              ..moveTo(x, y + 4)
              ..cubicTo(
                x + side * 8,
                y + 6,
                x + side * 17,
                y + 4,
                x + side * 19,
                y - 8,
              )
              ..cubicTo(x + side * 14, y + 2, x + side * 9, y + 1, x, y)
              ..close(),
            _metal,
            point,
          );
        }
        _gem(canvas, top + const Offset(0, -3), 8, 10, point);
        _gem(canvas, bottom, 6, 7.5, point);
      case CrestFrame.ice:
        // Cristais crescendo dos dois lados da pedra.
        const crystal = (
          Color(0xFFF2FDFF),
          Color(0xFF63D9FF),
          Color(0xFF1B6FA6),
        );
        for (final (at, length, width, lean) in const [
          (19.0, 9.0, 8.0, 5.0),
          (10.0, 14.0, 10.0, 4.0),
        ]) {
          for (final side in const [-1, 1]) {
            _spike(
              canvas,
              shield,
              side * at,
              length: length,
              width: width,
              lean: side * lean,
              tones: crystal,
              point: point,
            );
          }
        }
        _gem(canvas, top + const Offset(0, -3), 7, 10, point);
        _gem(canvas, bottom, 5.5, 7, point);
      case CrestFrame.thorns:
        // Garras presas por cima da borda.
        const bone = (Color(0xFFE4E8F2), Color(0xFF8790A6), Color(0xFF2B3143));
        final count = small ? 8 : 10;
        for (var i = 0; i < count; i++) {
          _spike(
            canvas,
            shield,
            (i + 0.5) * shield.length / count,
            length: 15,
            width: small ? 13 : 11,
            tones: bone,
            point: point,
          );
        }
    }
  }

  /// Pedra lapidada em losango: vermelha no ouro, azul no gelo.
  void _gem(Canvas canvas, Offset c, double w, double h, double point) {
    final (light, mid, dark) = _metal;
    final diamond = [
      c + Offset(0, -h),
      c + Offset(w, 0),
      c + Offset(0, h),
      c + Offset(-w, 0),
    ];
    _piece(
      canvas,
      Path()..addPolygon(diamond, true),
      Path()..addPolygon([diamond[0], diamond[1], diamond[2]], true),
      (light, mid, dark),
      point,
    );
    final stone = crest.frame == CrestFrame.ice
        ? AppColors.ice
        : AppColors.danger;
    final inner = [for (final p in diamond) Offset.lerp(c, p, 0.6)!];
    canvas
      ..drawPath(Path()..addPolygon(inner, true), Paint()..color = stone)
      ..drawPath(
        Path()..addPolygon([inner[1], inner[2], inner[3], c], true),
        Paint()..color = _night.withValues(alpha: 0.35),
      )
      ..drawPath(
        Path()..addPolygon([inner[0], c, inner[3]], true),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
  }

  void _symbol(Canvas canvas, _Shield shield, bool small, double point) {
    final color = Color(crest.colorC.argb);
    // Símbolo escuro ganha contorno e vãos claros, para não sumir.
    final isDark = crest.colorC.luminance < 0.06;
    final ink = isDark
        ? Color.lerp(color, Colors.white, 0.78)!
        : Color.lerp(color, _night, 0.86)!;
    // Pedra no alto da moldura: o símbolo desce e encolhe um pouco.
    final gem = crest.frame == CrestFrame.gold || crest.frame == CrestFrame.ice;
    final scale = shield.symbol * (gem ? 0.96 : 1) * (small ? 1.1 : 1);
    final parts = crestSymbolParts(crest.symbol);

    canvas
      ..save()
      ..translate(60, shield.center + (gem ? 2 : 0))
      ..scale(scale)
      ..translate(-50, -50);
    final unit = point / scale;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(5, unit * 1.5)
      ..color = ink;

    final fall = Paint()
      ..color = _night.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    for (final part in parts) {
      canvas.drawPath(part.body.shift(const Offset(2.5, 5)), fall);
    }

    const box = Rect.fromLTWH(0, 0, 100, 100);
    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(color, Colors.white, 0.3)!,
          color,
          Color.lerp(color, _night, 0.24)!,
        ],
        stops: const [0, 0.45, 1],
      ).createShader(box);
    final shade = Paint()
      ..color = Color.lerp(color, _night, 0.7)!.withValues(alpha: 0.42);
    final light = Paint()..color = Colors.white.withValues(alpha: 0.42);

    for (final part in parts) {
      canvas
        ..drawPath(part.body, outline)
        ..drawPath(part.body, fill)
        ..save()
        ..clipPath(part.body);
      if (part.shade case final path?) canvas.drawPath(path, shade);
      if (part.light case final path?) canvas.drawPath(path, light);
      if (!small) {
        if (part.lines case final path?) {
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = part.lineWidth
              ..color = ink.withValues(alpha: 0.7),
          );
        }
        // Quina de cima acesa.
        canvas.drawPath(
          Path.combine(
            PathOperation.difference,
            part.body,
            part.body.shift(const Offset(0.9, 1.6)),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.6),
        );
      }
      if (part.ink case final path?) {
        canvas.drawPath(path, Paint()..color = ink);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CrestPainter old) => old.crest != crest;
}
