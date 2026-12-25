part of 'floating_portal.dart';

// O movimento dos andares 4 a 10. As medidas são as do desenho das ilhas.

const _lava = Color(0xFFFF6A1F), _spark = Color(0xFFFFD35A);

/// Aparece e some ao longo da vida da partícula.
double _fade(double life) => sin(life * pi).clamp(0, 1);

Paint _fill(Color color, [double shown = 1]) =>
    Paint()..color = color.withValues(alpha: shown.clamp(0, 1));

Paint _stroke(Color color, double width, [double shown = 1]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = color.withValues(alpha: shown.clamp(0, 1));

/// Mancha sem borda. É um degradê: borrar a cada quadro pesaria no celular.
void _haze(
  Canvas canvas,
  Offset at,
  double rx,
  double ry,
  Color color,
  double shown,
) {
  if (shown <= 0) return;
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(rx, ry)
    ..drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: shown.clamp(0, 1)),
            color.withValues(alpha: shown.clamp(0, 1) * 0.55),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    )
    ..restore();
}

/// Brilho de quatro pontas.
void _twinkle(Canvas canvas, Offset at, double size, Color color) {
  if (size <= 0) return;
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final far = i.isEven ? size : size * 0.25;
    final point = at + Offset.fromDirection(i * pi / 4 - pi / 2, far);
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  canvas.drawPath(path..close(), _fill(color));
}

/// Faísca, neve ou poeira: sobe ou desce na coluna em que nasceu.
void _motes(
  Canvas canvas,
  double t, {
  required int count,
  required int seed,
  required double width,
  required double from,
  required double rise,
  required Color Function(double b) color,
  double sway = 14,
  double least = 1.6,
  double extra = 2.6,
}) => _each(t, count, seed, (i, life, a, b) {
  canvas.drawCircle(
    Offset(
      (a - 0.5) * width + sin(life * 2 * pi + i) * sway,
      from - life * rise,
    ),
    least + b * extra,
    _fill(color(b), _fade(life)),
  );
});

/// O que fica atrás da ilha: aurora, fumaça, clarão e luar.
class _BackPainter extends CustomPainter {
  const _BackPainter(this.place, this.t);

  final PortalPlace place;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    _toArt(canvas, size);
    switch (place) {
      case PortalPlace.wolves:
        _aurora(canvas, const Color(0xFF5FC8FF), 0.42, 0);
        _aurora(canvas, const Color(0xFF5AFFC4), 0.34, 1);
      case PortalPlace.forge:
        for (final (x, y, phase) in const [
          (-164.0, -300.0, 0.0),
          (-20.0, -262.0, 0.4),
        ]) {
          for (var i = 0; i < 5; i++) {
            final life = (t + i / 5 + phase) % 1;
            canvas.drawCircle(
              Offset(x + life * 46 + sin(life * 6 + i) * 8, y - life * 120),
              14 + life * 30,
              _fill(
                Color.lerp(
                  const Color(0xFF7A3A2C),
                  const Color(0xFF3A3238),
                  (life * 3).clamp(0, 1),
                )!,
                _fade(life) * 0.85,
              ),
            );
          }
        }
      case PortalPlace.castle:
        _haze(
          canvas,
          const Offset(20, -200),
          300,
          270,
          const Color(0xFF5C86FF),
          0.34 + 0.1 * _wave(t, 1),
        );
      case PortalPlace.dragon:
        _haze(
          canvas,
          const Offset(4, -290),
          210,
          160,
          const Color(0xFFFF4A1C),
          0.6 + 0.12 * _wave(t, 2),
        );
        for (var i = 0; i < 7; i++) {
          final life = (t + i / 7) % 1;
          canvas.drawCircle(
            Offset(
              4 + sin(life * 5 + i * 2) * 34 + (i.isOdd ? 70 : -70) * life,
              -296 - life * 96,
            ),
            18 + life * 34,
            _fill(
              Color.lerp(
                const Color(0xFF8A3626),
                const Color(0xFF4A2830),
                (life * 2.5).clamp(0, 1),
              )!,
              _fade(life) * 0.75,
            ),
          );
        }
      case _:
    }
  }

  /// Cortina de luz: cheia no meio, some para cima e para baixo.
  void _aurora(Canvas canvas, Color color, double shown, int k) {
    const columns = 24;
    final points = <Offset>[];
    final colors = <Color>[];
    final clear = color.withValues(alpha: 0);
    for (var i = 0; i <= columns; i++) {
      final along = i / columns, u = along * 16;
      final x = -300 + along * 600;
      final y = -250 + k * 60 + sin(u * 0.75 + k * 2 + 2 * pi * t) * 26;
      final edge = sin(along * pi);
      final h = (95 + sin(u * 1.3 - 2 * pi * t + k) * 30) * edge;
      points.addAll([Offset(x, y - h), Offset(x, y), Offset(x, y + h * 0.7)]);
      colors.addAll([clear, color.withValues(alpha: shown * edge), clear]);
    }
    canvas.drawVertices(
      Vertices(
        VertexMode.triangles,
        points,
        colors: colors,
        indices: [
          for (var i = 0; i < columns; i++)
            for (final row in const [0, 1]) ...[
              i * 3 + row,
              i * 3 + row + 1,
              i * 3 + row + 3,
              i * 3 + row + 1,
              i * 3 + row + 3,
              i * 3 + row + 4,
            ],
        ],
      ),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(_BackPainter old) => old.t != t || old.place != place;
}

/// Andar 4: bafo na boca da toca, neve e gelo que cintila.
void _wolves(Canvas canvas, double t) {
  for (var i = 0; i < 3; i++) {
    final life = (t * 2 + i / 3) % 1;
    _haze(
      canvas,
      Offset(66 - life * 60, -6 + life * 10),
      30 + life * 50,
      16 + life * 12,
      const Color(0xFFDFF6FF),
      (1 - life) * life * 2.6,
    );
  }
  _motes(
    canvas,
    t,
    count: 46,
    seed: 3,
    width: 600,
    from: -380,
    rise: -660,
    sway: 16,
    least: 1.8,
    extra: 3.4,
    color: (b) => Colors.white,
  );
  for (final (i, at) in const [
    Offset(-150, 40),
    Offset(-60, 70),
    Offset(20, 190),
    Offset(-120, 140),
    Offset(92, 170),
    Offset(150, 130),
  ].indexed) {
    _twinkle(canvas, at, 15 * _fade((t * 2 + i * 0.37) % 1), Colors.white);
  }
}

/// Andar 5: casulos que balançam e luz que corre pelos fios.
void _spiders(Canvas canvas, double t) {
  const silk = Color(0xFFFFE9F3), pink = Color(0xFFFF9ECB);
  final cocoon = Path()
    ..moveTo(0, -46)
    ..cubicTo(24, -44, 34, -8, 30, 20)
    ..cubicTo(26, 44, 12, 56, 0, 58)
    ..cubicTo(-12, 56, -26, 44, -30, 20)
    ..cubicTo(-34, -8, -24, -44, 0, -46);
  final shade = Path()
    ..moveTo(8, -44)
    ..cubicTo(26, -36, 34, -4, 30, 20)
    ..cubicTo(26, 44, 12, 56, 0, 58)
    ..cubicTo(18, 34, 20, -14, 8, -44);
  final wraps = Path()
    ..moveTo(-24, -18)
    ..cubicTo(-8, -8, 14, -10, 27, -20)
    ..moveTo(-30, 6)
    ..cubicTo(-10, 18, 14, 14, 31, 0)
    ..moveTo(-27, 30)
    ..cubicTo(-8, 36, 14, 32, 29, 20)
    ..moveTo(-20, -30)
    ..cubicTo(-4, -14, 18, 2, 30, 10)
    ..moveTo(-30, 18)
    ..cubicTo(-12, 8, 12, -10, 24, -28);
  for (final (x, y, h, k, phase) in const [
    (-160.0, 128.0, 104.0, 0.62, 0.0),
    (156.0, 128.0, 112.0, 0.72, 0.35),
    (-232.0, 74.0, 86.0, 0.5, 0.6),
  ]) {
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(_wave(t, 1, phase) * 0.12)
      ..drawLine(Offset.zero, Offset(0, h), _ink(7))
      ..drawLine(Offset.zero, Offset(0, h), _stroke(silk, 3))
      ..translate(0, h + 36 * k)
      ..scale(k)
      ..drawPath(cocoon, _fill(const Color(0xFFE9D5DF)))
      ..drawPath(shade, _fill(const Color(0xFFB594A8)))
      ..drawPath(wraps, _stroke(const Color(0xFF7D5A70), 3.5))
      ..drawPath(cocoon, _ink())
      ..restore();
  }
  const arch = Offset(6, -136), floor = Offset(0, 48);
  for (final (i, (from, to)) in const [
    (arch, Offset(-132, -130)),
    (arch, Offset(100, -194)),
    (arch, Offset(-52, -258)),
    (arch, Offset(138, -20)),
    (floor, Offset(-190, 60)),
    (floor, Offset(150, 92)),
    (floor, Offset(40, -26)),
  ].indexed) {
    final life = (t * 2 + i * 0.29) % 1;
    final at = Offset.lerp(from, to, life)!;
    canvas
      ..drawCircle(at, 9, _fill(pink, _fade(life) * 0.4))
      ..drawCircle(at, 4, _fill(Colors.white, _fade(life)));
  }
  final thread = Path()
    ..moveTo(-16, 0)
    ..cubicTo(-6, -12, 6, 12, 18, -2);
  _each(t, 8, 41, (i, life, a, b) {
    canvas
      ..save()
      ..translate((a - 0.5) * 520 + life * 60, 150 - life * 430)
      ..rotate(sin(life * 2 * pi + i) * 0.52)
      ..drawPath(thread, _stroke(silk, 2.4, _fade(life) * 0.8))
      ..restore();
  });
  _motes(
    canvas,
    t,
    count: 22,
    seed: 8,
    width: 430,
    from: 110,
    rise: 340,
    color: (b) => const Color(0xFFFF8CC4),
  );
}

/// Andar 6: a martelada solta fagulhas, e a lava corre e pinga.
void _forge(Canvas canvas, double t) {
  final beat = (t * 3) % 1 / 0.55;
  if (beat < 1) {
    _haze(canvas, const Offset(120, -88), 64, 64, _spark, (1 - beat) * 0.8);
    for (var i = 0; i < 18; i++) {
      final angle = -pi * (0.06 + 0.88 * _fixed(i + 5));
      final reach = (80 + _fixed(i * 3) * 130) * beat;
      final at = Offset(
        120 + cos(angle) * reach,
        -86 + sin(angle) * reach + 130 * beat * beat,
      );
      canvas.drawLine(
        at,
        at +
            Offset(
              -cos(angle) * 14 * (1 - beat),
              -sin(angle) * 14 * (1 - beat) - 6 * beat,
            ),
        _stroke(i % 3 == 0 ? Colors.white : _spark, 3.6, 1 - beat),
      );
    }
  }
  for (var i = 0; i < 6; i++) {
    final life = (t * 2 + i / 6) % 1;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-80 + life * 18, 16 + life * 180),
        width: 10,
        height: 16,
      ),
      _fill(const Color(0xFFFFF2B0), _fade(life) * 0.9),
    );
  }
  _each(t, 5, 19, (i, life, a, b) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-62 + (a - 0.5) * 22, 230 + life * life * 100),
        width: 10 - life * 4,
        height: 16 - life * 6,
      ),
      _fill(_lava, 1 - life),
    );
  });
  _motes(
    canvas,
    t,
    count: 28,
    seed: 2,
    width: 420,
    from: 90,
    rise: 420,
    color: (b) => b > 0.5 ? _spark : _lava,
  );
}

/// Andar 7: o caldeirão ferve, a chaminé fuma e os vaga-lumes passeiam.
void _swamp(Canvas canvas, double t) {
  const brew = Color(0xFFD9FF4A);
  for (var i = 0; i < 4; i++) {
    final life = (t + i / 4) % 1;
    _haze(
      canvas,
      Offset(134 + sin(life * 6 + i) * 18, -30 - life * 130),
      32 + life * 34,
      24 + life * 16,
      brew,
      _fade(life) * 0.34,
    );
    canvas.drawCircle(
      Offset(62 + life * 46 + sin(life * 6) * 6, -290 - life * 70),
      7 + life * 13,
      _fill(const Color(0xFF8F9A6A), _fade(life) * 0.45),
    );
  }
  _each(t, 9, 51, (i, life, a, b) {
    final at = Offset(
      134 + (a - 0.5) * 70 + sin(life * 6 + i) * 6,
      -10 - life * 120,
    );
    final radius = 3 + b * 7 * (0.5 + life * 0.5);
    canvas
      ..drawCircle(at, radius, _fill(brew, _fade(life) * 0.35))
      ..drawCircle(
        at,
        radius,
        _stroke(const Color(0xFFF2FFB0), 2.6, _fade(life)),
      );
  });
  for (var i = 0; i < 20; i++) {
    final p = _fixed(i + 3), q = _fixed(i * 5 + 2);
    final at = Offset(
      (p - 0.5) * 560 + _wave(t, 1, q) * 24 + _wave(t, 2, p) * 9,
      -250 + q * 400 + cos(2 * pi * (t + p)) * 20,
    );
    final shown = 0.25 + 0.75 * max(0, _wave(t, 2, p + q));
    canvas
      ..drawCircle(at, 11, _fill(brew, shown * 0.28))
      ..drawCircle(at, 4, _fill(const Color(0xFFFBFFC8), shown));
  }
  for (var i = 0; i < 3; i++) {
    _haze(
      canvas,
      Offset(-150 + i * 150 + _wave(t, 1, i * 0.33) * 30, 112 + i % 2 * 20),
      115,
      24,
      const Color(0xFFDFE89A),
      0.24,
    );
  }
}

/// Andar 8: a verga, o cubo e os blocos levitam sobre o portal.
void _ruins(Canvas canvas, double t) {
  const energy = Color(0xFF36F0D6);
  const sand = [Color(0xFFE6CF9A), Color(0xFFB89A66), Color(0xFF7F6844)];
  const dark = [Color(0xFFA88C5C), Color(0xFF957B50), Color(0xFF604D33)];
  final lit = 0.65 + 0.35 * _wave(t, 2);

  void face(List<Offset> points, Color color) => canvas
    ..drawPath(_shape(points), _fill(color))
    ..drawPath(_shape(points), _ink());

  void sign(int i, double x, double y, double scale) {
    canvas
      ..save()
      ..translate(x, y)
      ..scale(scale);
    for (final (color, width, shown) in [
      (energy, 11.0, 0.25 * lit),
      (energy, 4.6, lit),
      (const Color(0xFFEAFFFB), 1.7, lit),
    ]) {
      canvas.drawPath(_signs[i % _signs.length], _stroke(color, width, shown));
    }
    canvas.restore();
  }

  // Bloco de frente, com topo e lado.
  void slab(double y, double w, double h, double d) {
    final r = w / 2;
    face([
      Offset(r, y - h),
      Offset(r + d, y - h - d * 0.6),
      Offset(r + d, y - d * 0.6),
      Offset(r, y),
    ], sand[2]);
    face([
      Offset(-r, y - h),
      Offset(-r + d, y - h - d * 0.6),
      Offset(r + d, y - h - d * 0.6),
      Offset(r, y - h),
    ], sand[0]);
    face([
      Offset(-r, y - h),
      Offset(r, y - h),
      Offset(r, y),
      Offset(-r, y),
    ], sand[1]);
  }

  // Cubo visto de quina. Os sinais acompanham a inclinação das faces.
  void cube(
    double y,
    double a,
    double h,
    List<Color> colors, {
    (int, double, double, double)? left,
    (int, double, double, double)? right,
  }) {
    final b = a * 0.38;
    void onFace((int, double, double, double) mark, double lean, Offset at) {
      canvas
        ..save()
        ..transform(
          Float64List.fromList([
            1, lean, 0, 0, //
            0, 1, 0, 0, //
            0, 0, 1, 0, //
            at.dx, at.dy, 0, 1,
          ]),
        );
      sign(mark.$1, mark.$2, mark.$3, mark.$4);
      canvas.restore();
    }

    face([
      Offset(-a, y),
      Offset(0, y + b),
      Offset(0, y + b + h),
      Offset(-a, y + h),
    ], colors[1]);
    face([
      Offset(0, y + b),
      Offset(a, y),
      Offset(a, y + h),
      Offset(0, y + b + h),
    ], colors[2]);
    if (left != null) onFace(left, 0.38, Offset(-a, y));
    if (right != null) onFace(right, -0.38, Offset(0, y + b));
    face([
      Offset(-a, y),
      Offset(0, y - b),
      Offset(a, y),
      Offset(0, y + b),
    ], colors[0]);
  }

  void adrift(
    double x,
    double y,
    double phase,
    double rise,
    double turn,
    VoidCallback draw,
  ) {
    canvas
      ..save()
      ..translate(x, y + _wave(t, 1, phase) * rise)
      ..rotate(_wave(t, 1, phase + 0.2) * turn * pi / 180);
    draw();
    canvas.restore();
  }

  _haze(canvas, const Offset(0, -232), 90, 70, energy, 0.35 * lit + 0.1);
  adrift(-6, -252, 0.1, 6, 1.6, () {
    slab(24, 290, 46, 20);
    canvas.drawRect(const Rect.fromLTRB(-142, -19, -136, 21), _fill(sand[0]));
    for (var i = 0; i < 5; i++) {
      sign(i + 1, -108 + i * 54, 1, 1);
    }
    final crack = _stroke(const Color(0xFF4E3F2A), 4);
    canvas
      ..drawLine(const Offset(-80, -22), const Offset(-74, -6), crack)
      ..drawLine(const Offset(-74, -6), const Offset(-84, 4), crack)
      ..drawLine(const Offset(88, 24), const Offset(80, 8), crack);
  });
  adrift(-52, -322, 0.35, 8, 3, () {
    slab(20, 86, 38, 16);
    sign(2, 0, 1, 1);
  });
  adrift(50, -338, 0.6, 9, 4, () {
    slab(18, 52, 34, 13);
    sign(0, 0, 1, 0.9);
  });
  adrift(6, -376, 0.8, 7, 6, () => slab(10, 28, 18, 8));
  adrift(0, -96, 0.5, 9, 2.5, () {
    _haze(canvas, const Offset(0, 20), 105, 105, energy, 0.5 * lit + 0.15);
    cube(-22, 44, 56, sand, left: (2, 22, 29, 1.5), right: (5, 22, 29, 1.5));
    const top = [
      Offset(-16, -22),
      Offset(0, -28),
      Offset(16, -22),
      Offset(0, -16),
    ];
    canvas
      ..drawPath(_shape(top), _fill(energy))
      ..drawPath(_shape(top), _ink(3.5));
  });
  adrift(-262, -60, 0.2, 12, 8, () => cube(-14, 24, 28, sand));
  adrift(-238, -150, 0.7, 9, 8, () => cube(-9, 15, 18, sand));
  adrift(
    256,
    -96,
    0.45,
    12,
    8,
    () => cube(-14, 26, 30, sand, right: (0, 13, 16, 0.8)),
  );
  adrift(-150, 238, 0.55, 10, 9, () => cube(-12, 20, 24, dark));
  adrift(148, 226, 0.9, 10, 9, () => cube(-16, 27, 30, dark));
  for (var i = 0; i < 3; i++) {
    final life = (t + i / 3) % 1;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, 30 - life * 110),
        width: (66 - life * 24) * 2,
        height: (24 - life * 9) * 2,
      ),
      _stroke(energy, 3.5, _fade(life) * 0.75),
    );
  }
  _each(t, 26, 13, (i, life, a, b) {
    final x = (a - 0.5) * 430, y = 100 - life * 400, r = 2 + b * 3.4;
    canvas.drawPath(
      _shape([
        Offset(x, y - r * 1.5),
        Offset(x + r, y),
        Offset(x, y + r * 1.5),
        Offset(x - r, y),
      ]),
      _fill(b > 0.6 ? const Color(0xFFD6FFF8) : energy, _fade(life)),
    );
  });
}

/// Sinais inventados: não são letras de nenhum alfabeto.
final _signs = [
  for (final lines in const [
    [
      [Offset(-9, -3), Offset(0, -12), Offset(9, -3)],
      [Offset(-9, 10), Offset(0, 1), Offset(9, 10)],
    ],
    [
      [
        Offset(-9, 13),
        Offset(-9, -12),
        Offset(9, -12),
        Offset(9, 4),
        Offset(0, 4),
        Offset(0, -3),
      ],
    ],
    [
      [
        Offset(0, -14),
        Offset(10, 0),
        Offset(0, 14),
        Offset(-10, 0),
        Offset(0, -14),
      ],
      [Offset(0, -4), Offset(0, 4)],
    ],
    [
      [Offset(-10, -10), Offset(10, -10), Offset(0, 12), Offset(-10, -10)],
      [Offset(0, -3), Offset(0, -2)],
    ],
    [
      [
        Offset(-9, -12),
        Offset(9, -12),
        Offset(-9, 12),
        Offset(9, 12),
        Offset(-9, -12),
      ],
    ],
    [
      [
        Offset(-9, -8),
        Offset(0, -14),
        Offset(9, -8),
        Offset(9, 6),
        Offset(0, 14),
      ],
      [Offset(-9, -8), Offset(-9, 8)],
      [Offset(0, -3), Offset(0, 3)],
    ],
  ])
    lines.fold(Path(), (path, line) => path..addPolygon(line, false)),
];

/// Andar 9: a flâmula, o fogo azul e a luz que sai das espadas cravadas.
void _castle(Canvas canvas, double t) {
  const cold = Color(0xFF5C86FF), pale = Color(0xFFE9F0FF);
  final w = _wave(t, 2) * 6, v = _wave(t, 2, 0.3) * 6;
  final flag = Path()
    ..moveTo(181, -396)
    ..cubicTo(200, -404 + w, 216, -384 - w, 238, -394 + v)
    ..lineTo(226, -383 + v)
    ..lineTo(244, -371 + v)
    ..cubicTo(220, -364 - w, 202, -380 + w, 181, -372)
    ..close();
  canvas
    ..drawPath(flag, _fill(const Color(0xFFC5283F)))
    ..drawPath(flag, _ink(3.5));
  for (final (x, phase) in const [(-212.0, 0.1), (212.0, 0.6)]) {
    _haze(canvas, Offset(x, 31), 50, 50, cold, 0.55 + 0.12 * _wave(t, 5));
    _flame(canvas, t, Offset(x, 46), 0.62, cold, pale, phase);
  }
  // O brilho sobe pela lâmina gigante.
  canvas
    ..save()
    ..translate(-152, -52)
    ..rotate(-24 * pi / 180)
    ..drawOval(
      Rect.fromCenter(center: Offset(0, -40 - t * 190), width: 18, height: 52),
      _fill(const Color(0xFFDFE8FF), _fade(t) * 0.9),
    )
    ..restore();
  for (final (i, (x, y)) in const [
    (-112.0, 32.0),
    (104.0, 30.0),
    (-74.0, 48.0),
    (66.0, 56.0),
    (-126.0, 88.0),
    (136.0, 78.0),
  ].indexed) {
    for (final late in const [0.0, 0.5]) {
      final life = (t + i * 0.17 + late) % 1;
      canvas.drawPath(
        Path()
          ..moveTo(x + sin(life * 7 + i) * 9, y - 20 - life * 120)
          ..relativeQuadraticBezierTo(
            6 * sin(life * 9),
            10,
            0,
            20 * (1 - life) + 4,
          ),
        _stroke(const Color(0xFFA9C4FF), 4, _fade(life) * 0.8),
      );
    }
  }
  _each(t, 30, 61, (i, life, a, b) {
    canvas
      ..save()
      ..translate((a - 0.5) * 560 + life * 70, -360 + life * 560)
      ..rotate(life * 2 * pi + i * 0.7)
      ..drawPath(
        _shape([
          Offset(-3 - b * 2, 0),
          Offset(0, -2 - b),
          Offset(3 + b * 2, 0),
          Offset(0, 2 + b),
        ]),
        _fill(
          b > 0.75 ? const Color(0xFFFF6A80) : const Color(0xFFB9C8F5),
          _fade(life) * 0.8,
        ),
      )
      ..restore();
  });
  for (var i = 0; i < 4; i++) {
    _haze(
      canvas,
      Offset(-165 + i * 110 + _wave(t, 1, i * 0.25) * 28, 104 + i % 2 * 14),
      115,
      22,
      const Color(0xFFA9BCFF),
      0.24,
    );
  }
}

/// Andar 10: o vulcão cospe fogo, e o ouro cintila e transborda.
void _dragon(Canvas canvas, double t) {
  const heat = Color(0xFFFFF2B0);
  _each(t, 24, 71, (i, life, a, b) {
    canvas.drawCircle(
      Offset(
        2 + (a - 0.5) * 260 * life,
        -292 - 190 * life * (1.15 - life) * (1 + b * 0.4) + life * life * 90,
      ),
      5 - life * 3 + b * 2,
      _fill(b > 0.5 ? _spark : const Color(0xFFFF5A1F), 1 - life * life),
    );
  });
  for (var i = 0; i < 4; i++) {
    final life = (t + i / 4) % 1;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(
            -44 - life * 66 + sin(life * 9) * 7,
            -262 + life * 216,
          ),
          width: 8,
          height: 22,
        ),
        _fill(heat, _fade(life)),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(68 + life * 56 + sin(life * 8) * 4, -258 + life * 196),
          width: 6.8,
          height: 18,
        ),
        _fill(heat, _fade(life)),
      );
  }
  _each(t, 7, 33, (i, life, a, b) {
    final coin = Rect.fromCenter(
      center: Offset(26 + (a - 0.5) * 70, 186 + life * life * 150),
      width: 18,
      height: 7.2 + 8.8 * cos(life * 9 + i).abs(),
    );
    final shown = 1 - life * life;
    canvas
      ..drawOval(coin, _fill(const Color(0xFFFFCB3D), shown))
      ..drawOval(coin, _stroke(const Color(0xFF4A220A), 2.4, shown));
  });
  for (final (i, at) in const [
    Offset(-60, -60),
    Offset(36, -96),
    Offset(-110, 20),
    Offset(100, 30),
    Offset(0, 40),
    Offset(-30, 90),
    Offset(150, 56),
    Offset(0, -160),
    Offset(60, 96),
    Offset(-72, -100),
  ].indexed) {
    final shine = _fade((t * 2 + i * 0.37) % 1);
    _twinkle(canvas, at, 23 * shine, const Color(0xFFFFFBE0));
  }
  _motes(
    canvas,
    t,
    count: 30,
    seed: 5,
    width: 600,
    from: 140,
    rise: 480,
    sway: 16,
    least: 1.8,
    extra: 3,
    color: (b) => b > 0.5 ? _spark : const Color(0xFFFF5A1F),
  );
}
