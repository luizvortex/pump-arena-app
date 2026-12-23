import 'dart:math';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flutter/animation.dart' show Curves;

import 'reveal.dart';

/// Revelação do Covil: um slime cai do teto, quica, salta na câmera e
/// estoura. A gosma cobre a tela e escorre até mostrar a dungeon.
class SlimeReveal implements Reveal {
  SlimeReveal._(this._slime);

  static Future<SlimeReveal> load(Images images) async =>
      SlimeReveal._(await images.load('slime-salto.webp'));

  // Tempos em segundos, a partir da travessia do portal.
  static const _fallAt = 0.35;
  static const _landAt = 0.75;
  static const _crouchAt = 1.45;
  static const _leapAt = 1.8;
  static const _splatAt = 2.15;
  static const _slideAt = 2.55;
  static const _slideEnd = 4.1;

  static const _ink = Color(0xFF06160E);
  static const _dark = Color(0xFF1C6B40);
  static const _green = Color(0xFF38A866);
  static const _light = Color(0xFFB9F7D2);

  final Image _slime;

  @override
  double get end => 3.1;

  static double _between(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void render(Canvas canvas, Size size, double t) {
    if (t < _fallAt || t > _slideEnd) return;
    if (t < _splatAt + 0.1) _renderSlime(canvas, size, t);
    if (t >= _splatAt) _renderGoo(canvas, size, t);
  }

  void _renderSlime(Canvas canvas, Size size, double t) {
    final width = min(size.width * 0.74, size.height * 0.6);
    final height = width * _slime.height / _slime.width;
    final floor = size.height * 0.68;

    final fall = Curves.easeInQuad.transform(_between(t, _fallAt, _landAt));
    final leap = Curves.easeInCubic.transform(_between(t, _leapAt, _splatAt));

    // Achata ao cair e balança como gelatina, conservando o volume.
    final since = t - _landAt;
    final wobble = since < 0 ? -0.22 : 0.42 * exp(-5 * since) * cos(since * 17);
    final crouch =
        0.3 *
        Curves.easeOut.transform(_between(t, _crouchAt, _leapAt - 0.05)) *
        (1 - _between(t, _leapAt, _leapAt + 0.12));
    final squash = wobble + crouch - 0.2 * _between(t, _leapAt, _splatAt);
    final scale = 1 + 5 * leap;

    final foot = Offset(
      size.width / 2,
      lerpDouble(-height * 0.2, floor, fall)! + height * 1.6 * leap,
    );

    // Sombra no chão, que denuncia a queda.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(foot.dx, floor),
        width: width * (0.4 + 0.65 * fall),
        height: height * 0.16,
      ),
      Paint()
        ..color = const Color(
          0xFF000000,
        ).withValues(alpha: 0.7 * fall * (1 - leap))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    _renderDroplets(canvas, Offset(foot.dx, floor), width, since);

    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(scale * (1 + squash), scale * (1 - squash))
      ..drawImageRect(
        _slime,
        Offset.zero & Size(_slime.width.toDouble(), _slime.height.toDouble()),
        Rect.fromLTWH(-width / 2, -height, width, height),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  /// Respingos do impacto no chão.
  void _renderDroplets(Canvas canvas, Offset at, double width, double since) {
    if (since < 0 || since > 0.7) return;
    final random = Random(3);
    for (var i = 0; i < 16; i++) {
      final side = i.isEven ? 1 : -1;
      final vx = side * width * (0.5 + random.nextDouble() * 1.1);
      final vy = -width * (0.8 + random.nextDouble() * 1.2);
      final radius = 3 + random.nextDouble() * 6;
      final center =
          at +
          Offset(
            side * width * 0.3 + vx * since,
            vy * since + width * 4 * since * since,
          );
      if (center.dy > at.dy + 8) continue;
      _blob(canvas, center, radius);
    }
  }

  void _blob(Canvas canvas, Offset center, double radius) => canvas
    ..drawCircle(center, radius + 2, Paint()..color = _ink)
    ..drawCircle(center, radius, Paint()..color = _green)
    ..drawCircle(
      center - Offset(radius * 0.3, radius * 0.35),
      radius * 0.28,
      Paint()..color = _light,
    );

  void _renderGoo(Canvas canvas, Size size, double t) {
    final splat = Curves.easeOut.transform(
      _between(t, _splatAt, _splatAt + 0.14),
    );
    final slide = Curves.easeInQuad.transform(_between(t, _slideAt, _slideEnd));
    final path = splat < 1
        ? _splatPath(size, splat)
        : _sheetPath(size, slide, 0);

    canvas.drawPath(
      path,
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, size.height), [
          _green,
          _dark,
        ]),
    );
    if (splat == 1) {
      // Camada mais funda, com a mesma borda atrasada.
      canvas.drawPath(
        _sheetPath(size, slide, size.height * 0.09),
        Paint()..color = _dark.withValues(alpha: 0.55),
      );
    }
    canvas
      ..save()
      ..clipPath(path);
    _renderBubbles(canvas, size, t, slide);
    // Brilho molhado por dentro da borda.
    canvas
      ..drawPath(
        path.shift(const Offset(0, 9)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = _light.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      ..restore()
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6
          ..color = _ink,
      );
  }

  /// Estouro em estrela, do centro para fora.
  Path _splatPath(Size size, double p) {
    final center = size.center(Offset.zero);
    final reach = size.longestSide * 0.85 * p + 40;
    const steps = 120;
    final path = Path();
    for (var i = 0; i < steps; i++) {
      final a = 2 * pi * i / steps;
      final spike = pow((sin(a * 6 + 1) + 1) / 2, 3) * 0.5;
      final small = 0.12 * sin(a * 13 + 2);
      final at =
          center + Offset.fromDirection(a, reach * (0.7 + spike + small));
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    return path..close();
  }

  /// Gosma escorrendo: tudo abaixo de uma borda que desce em ritmos
  /// diferentes, deixando fios grossos para trás.
  Path _sheetPath(Size size, double slide, double delay) {
    final path = Path()..moveTo(-20, size.height + 40);
    for (var x = -20.0; x <= size.width + 20; x += 4) {
      final u = x / size.width;
      // Topos arredondados, de larguras diferentes, como gosma grossa.
      final strands = 0.34 * _bump(u * 2.7 + 0.1) + 0.2 * _bump(u * 4.3 + 0.55);
      final speed = 1.25 + 0.16 * sin(u * 5 + 1) - strands;
      final y = -40 + (size.height + 80) * slide * speed * 1.7;
      path.lineTo(x, y + delay * min(1, slide * 6));
    }
    return path
      ..lineTo(size.width + 20, size.height + 40)
      ..close();
  }

  /// Onda de topo largo e redondo, de 0 a 1, que se repete a cada unidade.
  static double _bump(double x) {
    final d = ((x % 1) - 0.5).abs() / 0.36;
    return d >= 1 ? 0 : pow(cos(d * pi / 2), 0.8).toDouble();
  }

  void _renderBubbles(Canvas canvas, Size size, double t, double slide) {
    final random = Random(11);
    for (var i = 0; i < 26; i++) {
      final radius = 6 + 34.0 * pow(random.nextDouble(), 2);
      final center = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height +
            size.height * slide * 1.4 +
            4 * sin(t * 5 + i),
      );
      canvas
        ..drawCircle(
          center,
          radius,
          Paint()..color = _light.withValues(alpha: 0.16),
        )
        ..drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = _ink.withValues(alpha: 0.6),
        )
        ..drawArc(
          Rect.fromCircle(center: center, radius: radius * 0.68),
          pi * 1.05,
          pi * 0.45,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = max(2, radius * 0.14)
            ..color = _light,
        );
    }
  }
}
