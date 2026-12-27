import 'dart:math';
import 'dart:ui';

import 'package:flutter/animation.dart' show Curves;

import '../features/dungeon/domain/dungeon.dart';
import 'reveal.dart';

/// As aberturas dos portais 4 a 10: algo do lugar cobre a tela e, ao sair,
/// mostra a dungeon. Nenhuma mostra inimigo.
class PlaceReveal implements Reveal {
  const PlaceReveal(this.kind);

  final DungeonReveal kind;

  // Em segundos, a partir da travessia do portal.
  static const _start = 0.35;
  static const _covered = 1.35;
  static const _leave = 1.9;
  static const _gone = 3.2;

  static const _ink = Color(0xFF05070C);
  static const _white = Color(0xFFFFFFFF);

  @override
  double get end => 2.5;

  static double _between(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void render(Canvas canvas, Size size, double t) {
    if (t < _start || t > _gone) return;
    final cover = _between(t, _start, _covered);
    final leave = _between(t, _leave, _gone);
    final screen = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(screen);
    switch (kind) {
      case DungeonReveal.claws:
        _claws(canvas, size, t, leave);
      case DungeonReveal.web:
        _web(canvas, size, cover, leave);
      case DungeonReveal.lava:
        _lava(canvas, size, t, leave);
      case DungeonReveal.fog:
        _fog(canvas, size, t, cover, leave);
      case DungeonReveal.stones:
        _stones(canvas, size, t, leave);
      case DungeonReveal.ghosts:
        _flames(canvas, size, t, cover, leave, const [
          Color(0xFF14286B),
          Color(0xFF2F62E8),
          Color(0xFF9CC4FF),
        ]);
      case DungeonReveal.fire:
        _flames(canvas, size, t, cover, leave, const [
          Color(0xFF7A1408),
          Color(0xFFF0561B),
          Color(0xFFFFD35A),
        ]);
      case DungeonReveal.eyes || DungeonReveal.skull || DungeonReveal.slime:
        break;
    }
    canvas.restore();
  }

  static void _glowing(Canvas canvas, Path path, Color color, double width) {
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 4
          ..color = color.withValues(alpha: 0.45 * color.a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 2),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
  }

  /// O escuro congelado leva três rasgos de uma vez, e eles se abrem.
  void _claws(Canvas canvas, Size size, double t, double leave) {
    final open = Curves.easeInOutCubic.transform(leave);
    final rips = Path();
    for (var i = 0; i < 3; i++) {
      final cut = Curves.easeOutCubic.transform(
        _between(t, 0.75 + i * 0.09, 1.05 + i * 0.09),
      );
      if (cut <= 0) continue;
      final from = Offset(size.width * (0.42 + i * 0.3), -size.height * 0.04);
      final to =
          from + Offset(-size.width * 0.5, size.height * (1 + 0.08)) * cut;
      final along = to - from;
      final side =
          Offset(along.dy, -along.dx) /
          along.distance *
          (size.width * (0.028 + 0.75 * open));
      final jag = Random(i + 5);
      final left = <Offset>[], right = <Offset>[];
      for (var k = 0; k <= 16; k++) {
        final u = k / 16;
        final wide = pow(sin(pi * (u * 0.94 + 0.03)), 0.6) as double;
        final at = Offset.lerp(from, to, u)!;
        left.add(at + side * (wide * (0.75 + jag.nextDouble() * 0.5)));
        right.add(at - side * (wide * (0.75 + jag.nextDouble() * 0.5)));
      }
      rips.addPath(
        Path()..addPolygon([...left, ...right.reversed], true),
        Offset.zero,
      );
    }
    final screen = Offset.zero & size;
    canvas
      ..saveLayer(screen, Paint())
      ..drawRect(
        screen,
        Paint()
          ..shader = Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            const [Color(0xFF16344B), Color(0xFF081019)],
          ),
      );
    _frost(canvas, size);
    canvas
      ..drawPath(rips, Paint()..blendMode = BlendMode.clear)
      ..restore();
    _glowing(
      canvas,
      rips,
      const Color(0xFFBDF1FF).withValues(alpha: 1 - leave),
      3,
    );
  }

  static void _frost(Canvas canvas, Size size) {
    final random = Random(4);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x3D8FE6FF);
    for (var i = 0; i < 34; i++) {
      final at = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final turn = random.nextDouble() * pi;
      final long = 14 + random.nextDouble() * 40;
      for (var k = 0; k < 6; k++) {
        final tip = at + Offset.fromDirection(turn + k * pi / 3, long);
        canvas
          ..drawLine(at, tip, line)
          ..drawLine(
            Offset.lerp(at, tip, 0.6)!,
            at + Offset.fromDirection(turn + k * pi / 3 + 0.35, long * 0.85),
            line,
          );
      }
    }
  }

  /// Fios saem do centro, a teia se fecha em volta e depois arrebenta.
  void _web(Canvas canvas, Size size, double cover, double leave) {
    final screen = Offset.zero & size;
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final reach = size.longestSide * 0.72;
    final away = Curves.easeInCubic.transform(leave);
    canvas.drawRect(
      screen,
      Paint()
        ..color = const Color(
          0xFF1A0A16,
        ).withValues(alpha: 0.93 * cover * (1 - leave)),
    );
    const spokes = 14;
    final random = Random(9);
    final angles = [
      for (var i = 0; i < spokes; i++)
        (i + random.nextDouble() * 0.5) * 2 * pi / spokes,
    ];
    // Ao arrebentar, cada fio encolhe para a borda.
    Offset at(int spoke, double u) =>
        center +
        Offset.fromDirection(
          angles[spoke % spokes] + away * 0.25 * (spoke.isEven ? 1 : -1),
          reach * (u + (1.15 - u) * away),
        );
    final web = Path();
    for (var i = 0; i < spokes; i++) {
      final from = at(i, 0);
      final to = Offset.lerp(from, at(i, 1), min(1, cover * 2))!;
      web
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
    }
    for (var ring = 1; ring <= 9; ring++) {
      final drawn = _between(cover, 0.3 + ring * 0.05, 0.5 + ring * 0.055);
      final u = pow(ring / 9, 1.35).toDouble();
      for (var i = 0; i < (spokes * drawn).floor(); i++) {
        final a = at(i, u), b = at(i + 1, u);
        // O fio cede para o centro.
        final sag = Offset.lerp(Offset.lerp(a, b, 0.5), center, 0.13)!;
        web
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(sag.dx, sag.dy, b.dx, b.dy);
      }
    }
    _glowing(
      canvas,
      web,
      const Color(0xFFFFC3E2).withValues(alpha: 1 - away),
      1.8,
    );
  }

  /// Uma pancada racha a placa de ferro; as rachaduras brilham e ela cai.
  void _lava(Canvas canvas, Size size, double t, double leave) {
    const hitAt = 0.8;
    final center = Offset(size.width * 0.5, size.height * 0.45);
    final crack = Curves.easeOutCubic.transform(_between(t, hitAt, 1.5));
    final fall = Curves.easeInCubic.transform(leave);
    const parts = 11;
    final random = Random(12);
    final cuts = [
      for (var i = 0; i < parts; i++)
        (i + 0.15 + random.nextDouble() * 0.7) * 2 * pi / parts,
    ];
    final reach = size.longestSide;
    List<Offset> seam(int i) {
      final jag = Random(i % parts + 40);
      final angle = cuts[i % parts];
      return [
        center,
        for (var k = 1; k <= 8; k++)
          center +
              Offset.fromDirection(
                angle + (jag.nextDouble() - 0.5) * 0.3 / sqrt(k),
                reach * k / 8,
              ),
      ];
    }

    final light = Path();
    for (var i = 0; i < parts; i++) {
      final from = seam(i), to = seam(i + 1);
      final middle =
          cuts[i] + ((cuts[(i + 1) % parts] - cuts[i]) % (2 * pi)) / 2;
      final push =
          Offset.fromDirection(middle, size.width * 0.35 * fall) +
          Offset(0, size.height * (2 + (i % 3) * 0.3) * fall * fall);
      canvas.drawPath(
        (Path()..addPolygon([...from, ...to.reversed], true)).shift(push),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF241A1C)
              : const Color(0xFF1C1518),
      );
      final shown = (from.length * crack).ceil();
      if (shown > 1) {
        light.addPath(Path()..addPolygon(from.sublist(0, shown), false), push);
      }
    }
    final hot = 1 - fall;
    _glowing(canvas, light, const Color(0xFFFF7A2E).withValues(alpha: hot), 7);
    _glowing(
      canvas,
      light,
      const Color(0xFFFFE2A0).withValues(alpha: hot),
      2.4,
    );
    // O clarão e as fagulhas da pancada.
    final since = t - hitAt;
    if (since < 0 || since > 1.2) return;
    final flash = max(0.0, 1 - since * 3);
    canvas.drawCircle(
      center,
      size.width * 0.7,
      Paint()
        ..shader = Gradient.radial(center, size.width * 0.7, [
          const Color(0xFFFFE9B8).withValues(alpha: flash),
          const Color(0x00FF7A2E),
        ]),
    );
    final sparks = Random(3);
    for (var i = 0; i < 40; i++) {
      final speed = Offset.fromDirection(
        sparks.nextDouble() * 2 * pi,
        size.width * (0.3 + sparks.nextDouble()),
      );
      Offset where(double s) =>
          center + speed * s + Offset(0, size.height * 0.5 * s * s);
      canvas.drawLine(
        where(since),
        where(max(0, since - 0.04)),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = const Color(
            0xFFFFB347,
          ).withValues(alpha: max(0, 1 - since / 1.2)),
      );
    }
  }

  /// A névoa entra pelos lados, luzes se acendem nela, e ela se desfaz.
  void _fog(Canvas canvas, Size size, double t, double cover, double leave) {
    final random = Random(21);
    final screen = Offset.zero & size;
    canvas.drawRect(
      screen,
      Paint()
        ..color = const Color(
          0xFF11150A,
        ).withValues(alpha: 0.9 * cover * (1 - leave)),
    );
    final enter = Curves.easeOutCubic.transform(cover);
    for (var i = 0; i < 26; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final home = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final radius = size.width * (0.24 + random.nextDouble() * 0.26);
      final at =
          home +
          Offset(
            side * size.width * (1.1 * (1 - enter) + 1.2 * leave * leave) +
                14 * sin(t * 1.4 + i),
            8 * cos(t * 1.1 + i * 2),
          );
      canvas.drawCircle(
        at,
        radius,
        Paint()
          ..shader = Gradient.radial(at, radius, [
            Color.lerp(
              const Color(0xFF5B6B28),
              const Color(0xFF2C3A1C),
              random.nextDouble(),
            )!.withValues(alpha: 0.75 * (1 - leave)),
            const Color(0x002C3A1C),
          ]),
      );
    }
    for (var i = 0; i < 9; i++) {
      final lit = _between(t, 0.95 + i * 0.08, 1.25 + i * 0.08) * (1 - leave);
      final at = Offset(
        size.width * (0.1 + random.nextDouble() * 0.8) + 9 * sin(t * 2 + i),
        size.height * (0.18 + random.nextDouble() * 0.6) - 26 * leave,
      );
      if (lit <= 0) continue;
      final radius = 26 + random.nextDouble() * 34;
      canvas
        ..drawCircle(
          at,
          radius,
          Paint()
            ..shader = Gradient.radial(at, radius, [
              const Color(0xFFE9F56A).withValues(alpha: 0.85 * lit),
              const Color(0x00B7D02E),
            ]),
        )
        ..drawCircle(
          at,
          4,
          Paint()..color = const Color(0xFFFCFFD8).withValues(alpha: lit),
        );
    }
  }

  /// Blocos sobem e fecham um muro; as runas se acendem e ele se abre ao meio.
  void _stones(Canvas canvas, Size size, double t, double leave) {
    const columns = 5;
    final wide = size.width / columns;
    final tall = wide * 0.62;
    final rows = (size.height / tall).ceil();
    final open = Curves.easeInOutCubic.transform(leave) * size.width * 0.62;
    final shade = Random(8);
    for (var row = 0; row < rows; row++) {
      final slip = row.isOdd ? wide / 2 : 0.0;
      for (var col = 0; col <= columns; col++) {
        final dark = shade.nextDouble();
        final rise = Curves.easeOutCubic.transform(
          _between(
            t,
            _start + (rows - row) / rows * 0.5 + dark * 0.1,
            _start + 0.4 + (rows - row) / rows * 0.5 + dark * 0.1,
          ),
        );
        final left = col * wide - slip;
        final half = left + wide / 2 < size.width / 2 ? -1 : 1;
        final block = Rect.fromLTWH(
          left + half * open,
          row * tall + (1 - rise) * size.height,
          wide,
          tall,
        );
        canvas
          ..drawRect(block, Paint()..color = _ink)
          ..drawRRect(
            RRect.fromRectAndRadius(block.deflate(2), const Radius.circular(5)),
            Paint()
              ..color = Color.lerp(
                const Color(0xFF3A3326),
                const Color(0xFF55492F),
                dark,
              )!,
          )
          ..drawLine(
            block.topLeft + const Offset(8, 4),
            block.topRight + const Offset(-8, 4),
            Paint()
              ..strokeWidth = 2
              ..color = const Color(0x55C9AE79),
          );
      }
    }
    // Um selo de runas no meio, metade em cada lado do muro.
    final lit = _between(t, 1.2, 1.6) * (1 - _between(t, _leave + 0.5, _gone));
    if (lit <= 0) return;
    final center = Offset(size.width / 2, size.height * 0.42);
    final radius = size.width * 0.27;
    for (final half in const [-1.0, 1.0]) {
      final rune = Path()
        ..addArc(
          Rect.fromCircle(center: center, radius: radius),
          half < 0 ? pi / 2 : -pi / 2,
          pi,
        )
        ..addArc(
          Rect.fromCircle(center: center, radius: radius * 0.72),
          half < 0 ? pi / 2 : -pi / 2,
          pi,
        );
      for (var i = 0; i < 4; i++) {
        final a = -pi / 2 + half * (0.35 + i * 0.8);
        final from = center + Offset.fromDirection(a, radius * 0.72);
        final to = center + Offset.fromDirection(a + half * 0.14, radius);
        rune
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy);
      }
      rune
        ..moveTo(center.dx, center.dy - radius * 0.45)
        ..lineTo(center.dx + half * radius * 0.4, center.dy)
        ..lineTo(center.dx, center.dy + radius * 0.45);
      _glowing(
        canvas,
        rune.shift(Offset(half * open, 0)),
        const Color(0xFF7CFFEA).withValues(alpha: lit),
        3,
      );
    }
  }

  /// O fogo sobe, enche a tela de labaredas e passa por cima da câmera.
  void _flames(
    Canvas canvas,
    Size size,
    double t,
    double cover,
    double leave,
    List<Color> colors,
  ) {
    final tall = size.height;
    final rise = Curves.easeIn.transform(cover);
    final lift = Curves.easeInQuad.transform(leave) * tall * 1.5;
    final dark = Color.lerp(colors.first, _ink, 0.6)!;
    // O fundo fechado atrás das labaredas, com a barra de baixo em chamas.
    final top = tall * (1.1 - 1.3 * rise) - lift;
    final bottom = tall * 1.1 - lift;
    final body = Path()..moveTo(-10, bottom);
    for (var x = -10.0; x <= size.width + 10; x += 6) {
      body.lineTo(x, top - tall * 0.13 * _tongue(x / size.width, t, 0));
    }
    for (var x = size.width + 10; x >= -10; x -= 6) {
      body.lineTo(x, bottom - tall * 0.16 * _tongue(x / size.width, t, 5));
    }
    canvas.drawPath(
      body..close(),
      Paint()
        ..color = dark
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Cada labareda nasce, sobe balançando e some; onde se juntam, clareia.
    final random = Random(31);
    for (var i = 0; i < 90; i++) {
      final x = random.nextDouble() * size.width;
      final home = random.nextDouble();
      final big = 1 + random.nextDouble() * 0.9;
      final life = (t * (0.7 + random.nextDouble() * 0.5) + i * 0.37) % 1.0;
      final foot = tall * (0.12 + home * 1.05) - tall * 0.14 * life;
      if (foot - tall * 0.05 < top || foot > bottom + tall * 0.04) continue;
      final light = sin(pi * life);
      final high = tall * 0.17 * big * (0.5 + 0.5 * light);
      final wide = size.width * 0.075 * big * (0.4 + 0.6 * light);
      final sway = wide * 1.1 * sin(t * 5 + i * 1.7);
      final tip = Offset(x + sway, foot - high);
      final flame = Path()
        ..moveTo(tip.dx, tip.dy)
        ..cubicTo(
          x - sway * 0.8 - wide * 0.2,
          foot - high * 0.6,
          x - wide * 1.5,
          foot - high * 0.25,
          x,
          foot,
        )
        ..cubicTo(
          x + wide * 1.5,
          foot - high * 0.2,
          x - sway * 0.8 + wide * 0.7,
          foot - high * 0.55,
          tip.dx,
          tip.dy,
        );
      canvas.drawPath(
        flame,
        Paint()
          ..blendMode = BlendMode.plus
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, wide * 0.16)
          ..shader = Gradient.linear(
            tip,
            Offset(x, foot),
            [
              colors[0].withValues(alpha: 0),
              colors[1].withValues(alpha: 0.6 * light),
              colors[2].withValues(alpha: 0.5 * light),
              colors[0].withValues(alpha: 0),
            ],
            const [0, 0.4, 0.75, 1],
          ),
      );
    }
    final embers = Random(17);
    for (var i = 0; i < 46; i++) {
      final born = embers.nextDouble() * 2;
      final age = t - _start - born * 0.7;
      final x = embers.nextDouble() * size.width;
      final speed = 0.5 + embers.nextDouble() * 0.7;
      if (age < 0) continue;
      final at = Offset(x + 16 * sin(t * 4 + i), tall * (1.05 - speed * age));
      canvas.drawCircle(
        at,
        1.5 + embers.nextDouble() * 2.5,
        Paint()
          ..color = Color.lerp(
            colors.last,
            _white,
            0.35,
          )!.withValues(alpha: 1 - leave),
      );
    }
  }

  /// Altura da labareda em [u] (0 a 1 na largura): pontas finas que dançam.
  static double _tongue(double u, double t, double phase) {
    final sway = u * 4.2 + 0.12 * sin(u * 11 + t * 6 + phase) + phase;
    final spike = 1 - (2 * (sway - sway.floorToDouble()) - 1).abs();
    final size = 0.55 + 0.45 * sin(sway.floor() * 2.7 + t * 4 + phase);
    return pow(spike, 1.7) * size;
  }
}
