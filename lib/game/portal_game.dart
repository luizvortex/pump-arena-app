import 'dart:math';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../features/dungeon/domain/dungeon.dart';
import 'place_reveal.dart';
import 'reveal.dart';
import 'skull_reveal.dart';
import 'slime_reveal.dart';

/// Abertura da dungeon: uma fenda corta o escuro, vira portal e a câmera
/// atravessa até a dungeon, que se apresenta conforme o [reveal].
class PortalGame extends FlameGame {
  PortalGame({
    required this.scene,
    required this.reveal,
    required this.title,
    required this.subtitle,
    required this.onDone,
  });

  /// Momentos da abertura, em segundos.
  static const _crackEnd = 1.0;
  static const _openEnd = 2.1;
  static const _crossStart = 2.5;
  static const _crossEnd = 3.4;

  /// Quando o cenário e o título aparecem de vez.
  double get _titleStart => _crossEnd + (_reveal?.end ?? 0.3);
  double get _duration => _titleStart + 2.5;

  static const _white = Color(0xFFFFFFFF);
  static const _ice = Color(0xFFB8F1FF);
  static const _cyan = Color(0xFF1CB8EA);
  static const _deep = Color(0xFF2B3FD6);

  static final _scenes = Images(prefix: 'assets/game/scenes/');

  /// Olhos no escuro: posição na tela, tamanho e quando abrem.
  static const _eyes = [
    (0.50, 0.40, 1.5, 0.0),
    (0.22, 0.48, 1.0, 0.25),
    (0.79, 0.46, 1.1, 0.4),
    (0.36, 0.57, 0.8, 0.6),
    (0.66, 0.58, 0.9, 0.7),
    (0.11, 0.61, 0.7, 0.85),
    (0.90, 0.60, 0.7, 0.95),
  ];

  final String scene;
  final DungeonReveal reveal;
  final String title;
  final String subtitle;
  final void Function() onDone;

  final _random = Random(7);
  final List<_Mote> _motes = [];
  Image? _image;

  /// Nulo para os olhos, que são desenhados aqui mesmo.
  Reveal? _reveal;
  double _time = 0;
  bool _done = false;

  late final _titlePainter = _text(title, 36, 'BarlowCondensed_800italic', 1);
  late final _titleGlow = _text(
    title,
    36,
    'BarlowCondensed_800italic',
    1,
    glow: true,
  );
  late final _subtitlePainter = _text(subtitle, 16, 'Inter_700', 5);

  @override
  Color backgroundColor() => const Color(0xFF000000);

  @override
  Future<void> onLoad() async {
    _reveal = switch (reveal) {
      DungeonReveal.eyes => null,
      DungeonReveal.skull => await SkullReveal.load(_scenes),
      DungeonReveal.slime => await SlimeReveal.load(_scenes),
      _ => PlaceReveal(reveal),
    };
    _image = await _scenes.load(scene);
  }

  /// Avanço de 0 a 1 entre dois momentos.
  double _between(double from, double to) =>
      ((_time - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void update(double dt) {
    super.update(dt);
    if (_image == null || _done) return;
    final step = min(dt, 0.05);
    _time += step;

    // Faíscas são sugadas para a fenda até a travessia.
    if (_time < _crossStart && _random.nextDouble() < step * 70) {
      _motes.add(_Mote(_random));
    }
    for (final m in _motes) {
      m.age += step;
    }
    _motes.removeWhere((m) => m.age >= m.life);

    if (_time >= _duration) {
      _done = true;
      onDone();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final image = _image;
    if (image == null) return;
    final screen = Offset.zero & Size(size.x, size.y);
    final center = Offset(size.x / 2, size.y * 0.44);

    final cross = Curves.easeInCubic.transform(
      _between(_crossStart, _crossEnd),
    );
    // Tremor quando a fenda abre.
    final quake =
        _between(_crackEnd - 0.2, _crackEnd) *
        (1 - _between(_crackEnd, _openEnd));
    canvas
      ..save()
      ..translate(sin(_time * 91) * 5 * quake, cos(_time * 77) * 4 * quake);

    if (cross < 1) {
      _renderHalo(canvas, center, cross);
      _renderMotes(canvas, center);
      final portal = _portalPath(center, cross);
      canvas
        ..save()
        ..clipPath(portal);
      _renderScene(canvas, image, screen, center);
      canvas.restore();
      _renderRim(canvas, center, cross, portal);
    } else {
      _renderScene(canvas, image, screen, center);
    }
    canvas.restore();

    final reveal = _reveal;
    if (reveal == null) {
      _renderEyes(canvas);
    } else {
      reveal.render(canvas, screen.size, _time - _crossEnd);
    }
    _renderFlash(canvas, screen);
    _renderTitle(canvas, screen);
  }

  /// Meia largura e meia altura do portal no momento.
  Size _portalRadius(double cross) {
    final crack = Curves.easeInOutCubic.transform(_between(0.15, _crackEnd));
    final open = Curves.easeOutBack.transform(_between(_crackEnd, _openEnd));
    final grow = 1 + 9 * cross;
    return Size(
      (2 + (size.x * 0.27) * open) * grow,
      max(1, min(size.y * 0.27, size.x * 0.6) * crack) * grow,
    );
  }

  /// Elipse de bordas vivas, pontuda enquanto é só uma fenda.
  Path _portalPath(
    Offset center,
    double cross, {
    double inflate = 0,
    double phase = 0,
  }) {
    final radius = _portalRadius(cross);
    final open = _between(_crackEnd, _openEnd);
    const steps = 96;
    final path = Path();
    for (var i = 0; i < steps; i++) {
      final a = i / steps * 2 * pi;
      final wave =
          sin(a * 5 + _time * 3.1 + phase) * 0.5 +
          sin(a * 9 - _time * 4.3 + phase * 2) * 0.3 +
          sin(a * 17 + _time * 6.7) * 0.2;
      final wobble = 1 + 0.045 * wave * open;
      final side = cos(a);
      // Potência alta afina as pontas.
      final taper = lerpDouble(side * side * side, side, open) ?? side;
      final point = Offset(
        center.dx + taper * (radius.width * wobble + inflate),
        center.dy + sin(a) * (radius.height * wobble + inflate * 1.2),
      );
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  void _renderHalo(Canvas canvas, Offset center, double cross) {
    final radius = _portalRadius(cross);
    final strength = _between(0.1, _openEnd);
    final reach = radius.height * 1.9 + 30;
    canvas.drawCircle(
      center,
      reach,
      Paint()
        ..shader = Gradient.radial(
          center,
          reach,
          [
            _cyan.withValues(alpha: 0.42 * strength),
            _deep.withValues(alpha: 0.2 * strength),
            _deep.withValues(alpha: 0),
          ],
          [0, 0.55, 1],
        ),
    );
  }

  void _renderMotes(Canvas canvas, Offset center) {
    for (final m in _motes) {
      final t = m.age / m.life;
      final distance = size.y * 0.42 * m.reach * (1 - t * t);
      final angle = m.angle + 1.4 * t * t;
      final at = center + Offset.fromDirection(angle, distance);
      final tail =
          center + Offset.fromDirection(angle - 0.05, distance + 14 * t + 3);
      canvas.drawLine(
        at,
        tail,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = m.width
          ..color = _ice.withValues(alpha: min(1, t * 3) * 0.9),
      );
    }
  }

  void _renderRim(Canvas canvas, Offset center, double cross, Path portal) {
    final open = _between(_crackEnd, _openEnd);
    final grow = 1 + 2.5 * cross;
    void stroke(Path path, double width, Color color, [double blur = 0]) =>
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = width * grow
            ..color = color
            ..maskFilter = blur == 0
                ? null
                : MaskFilter.blur(BlurStyle.normal, blur * grow),
        );

    stroke(portal, 26, _deep, 18);
    stroke(portal, 16, _cyan, 8);
    // Véus de energia soltos em volta.
    for (var i = 1; i <= 3; i++) {
      stroke(
        _portalPath(center, cross, inflate: 7.0 * i * open, phase: i * 2.1),
        3.5 - i * 0.8,
        _cyan.withValues(alpha: (0.75 - i * 0.17) * open),
      );
    }
    stroke(portal, 7, _ice);
    stroke(portal, 3, _white);
    _renderBolts(canvas, center, cross, grow);
  }

  /// Raios curtos que saltam da borda e mudam 14 vezes por segundo.
  void _renderBolts(Canvas canvas, Offset center, double cross, double grow) {
    final radius = _portalRadius(cross);
    final seed = Random((_time * 14).floor());
    final count = 3 + (4 * _between(_crackEnd, _openEnd)).round();
    for (var i = 0; i < count; i++) {
      final a = seed.nextDouble() * 2 * pi;
      var at = center + Offset(cos(a) * radius.width, sin(a) * radius.height);
      final path = Path()..moveTo(at.dx, at.dy);
      for (var j = 0; j < 4; j++) {
        at += Offset.fromDirection(
          a + (seed.nextDouble() - 0.5) * 2.2,
          (8 + seed.nextDouble() * 16) * grow,
        );
        path.lineTo(at.dx, at.dy);
      }
      canvas
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * grow
            ..color = _cyan.withValues(alpha: 0.7)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        )
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 * grow
            ..color = _white,
        );
    }
  }

  /// O cenário aproxima devagar e escurece para os olhos aparecerem.
  void _renderScene(Canvas canvas, Image image, Rect screen, Offset center) {
    final zoom =
        1 + 0.1 * Curves.easeOut.transform(_between(_openEnd, _duration));
    final scale =
        max(screen.width / image.width, screen.height / image.height) * zoom;
    final target = Rect.fromCenter(
      center: screen.center,
      width: image.width * scale,
      height: image.height * scale,
    );
    final dark = _between(_crossEnd - 0.3, _crossEnd + 0.4);
    final show = Curves.easeInOut.transform(
      _between(_titleStart + 1.3, _duration),
    );
    canvas
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        target,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(
        screen.inflate(20),
        Paint()
          ..color = const Color(0xFF05090B).withValues(
            alpha: dark * (_reveal == null ? 0.82 - 0.24 * show : 0.5),
          ),
      );
  }

  void _renderEyes(Canvas canvas) {
    for (final (x, y, scale, delay) in _eyes) {
      final start = _crossEnd + 0.15 + delay;
      final open = Curves.easeOutBack.transform(_between(start, start + 0.22));
      if (open <= 0) continue;
      // Piscam uma vez, cada par no seu tempo.
      final blinkAt = start + 0.9 + delay * 0.6;
      final blink = 1 - sin(pi * _between(blinkAt, blinkAt + 0.2));
      final height = open * max(0.05, blink);
      final center = Offset(size.x * x, size.y * y);
      final gap = 13.0 * scale;
      for (final side in const [-1.0, 1.0]) {
        canvas
          ..save()
          ..translate(center.dx + side * gap, center.dy)
          ..rotate(side * -0.32);
        final w = 9.0 * scale;
        final h = 5.0 * scale * height;
        final eye = Path()
          ..moveTo(-w, 0)
          ..quadraticBezierTo(0, -h * 1.1, w, 0)
          ..quadraticBezierTo(0, h * 1.9, -w, 0)
          ..close();
        canvas
          ..drawPath(
            eye,
            Paint()
              ..color = const Color(0xFFFF8A00)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 * scale),
          )
          ..drawPath(eye, Paint()..color = const Color(0xFFFFD23E))
          ..drawOval(
            Rect.fromCenter(
              center: Offset(0, h * 0.2),
              width: 2.6 * scale,
              height: h * 1.4,
            ),
            Paint()..color = const Color(0xFF2A0A00),
          )
          ..restore();
      }
    }
  }

  void _renderFlash(Canvas canvas, Rect screen) {
    final up = _between(_crossEnd - 0.25, _crossEnd);
    final down = _between(_crossEnd, _crossEnd + 0.45);
    final alpha = up * (1 - down);
    if (alpha <= 0) return;
    canvas.drawRect(screen, Paint()..color = _ice.withValues(alpha: alpha));
  }

  void _renderTitle(Canvas canvas, Rect screen) {
    final show = Curves.easeOut.transform(
      _between(_titleStart, _titleStart + 0.6),
    );
    if (show <= 0) return;
    final top = screen.height * 0.7;
    canvas.saveLayer(screen, Paint()..color = _white.withValues(alpha: show));
    for (final painter in [_subtitlePainter, _titlePainter, _titleGlow]) {
      painter.layout(maxWidth: screen.width - 48);
    }
    void centered(TextPainter painter, double y) =>
        painter.paint(canvas, Offset((screen.width - painter.width) / 2, y));
    centered(_subtitlePainter, top + 16 * (1 - show));
    centered(_titleGlow, top + 32);
    centered(_titlePainter, top + 32);
    canvas.restore();
  }

  static TextPainter _text(
    String text,
    double size,
    String font,
    double spacing, {
    bool glow = false,
  }) => TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: font,
        fontSize: size,
        height: 1.2,
        letterSpacing: spacing,
        fontWeight: FontWeight.bold,
        foreground: Paint()
          ..color = glow || font == 'Inter_700' ? _cyan : _white
          ..maskFilter = glow
              ? const MaskFilter.blur(BlurStyle.normal, 14)
              : null,
      ),
    ),
  );
}

/// Faísca que espirala para dentro do portal.
class _Mote {
  _Mote(Random random)
    : angle = random.nextDouble() * 2 * pi,
      reach = 0.6 + random.nextDouble() * 0.7,
      width = 1 + random.nextDouble() * 2,
      life = 0.6 + random.nextDouble() * 0.6;

  final double angle;
  final double reach;
  final double width;
  final double life;
  double age = 0;
}
