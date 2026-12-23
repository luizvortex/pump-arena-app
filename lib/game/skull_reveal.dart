import 'dart:math';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flutter/animation.dart' show Curves;

import 'reveal.dart';

/// Revelação da Cripta: uma caveira surge do escuro, o fogo acende nas
/// órbitas, ela abre a boca e a câmera mergulha em um dos olhos.
class SkullReveal implements Reveal {
  SkullReveal._(this._cranium, this._jaw);

  static Future<SkullReveal> load(Images images) async => SkullReveal._(
    await images.load('caveira-cranio.webp'),
    await images.load('caveira-mandibula.webp'),
  );

  // Tempos em segundos, a partir da travessia do portal.
  static const _igniteAt = 1.0;
  static const _roarAt = 1.5;
  static const _diveStart = 2.1;

  /// Fim do mergulho: a tela está tomada pelo fogo.
  static const _diveEnd = 2.9;

  @override
  double get end => _diveEnd;

  // Medidas em pixels da arte.
  static const _middle = Offset(385, 480);
  static const _hinge = Offset(235, 620);
  static const _eye = Offset(415, 495);
  static const _farEye = Offset(655, 510);

  static const _core = Color(0xFFF2FDFF);
  static const _pale = Color(0xFF8DEBFF);
  static const _blue = Color(0xFF159BFF);
  static const _deep = Color(0xFF1B3BD6);

  final Image _cranium;
  final Image _jaw;

  static double _between(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  void render(Canvas canvas, Size size, double t) {
    if (t < 0 || t > _diveEnd + 0.4) return;
    final screen = Offset.zero & size;
    if (t < _diveEnd) {
      canvas.drawRect(screen, Paint()..color = const Color(0xFF02050A));
      _renderSkull(canvas, size, t);
    }
    // O fogo toma a tela e se dissolve na dungeon.
    final fill =
        _between(t, _diveEnd - 0.12, _diveEnd) *
        (1 - _between(t, _diveEnd, _diveEnd + 0.4));
    if (fill > 0) {
      canvas.drawRect(screen, Paint()..color = _pale.withValues(alpha: fill));
    }
  }

  void _renderSkull(Canvas canvas, Size size, double t) {
    final appear = Curves.easeOutCubic.transform(_between(t, 0, 0.9));
    final ignite = _between(t, _igniteAt, _igniteAt + 0.18);
    final roar = Curves.easeOutBack.transform(
      _between(t, _roarAt, _roarAt + 0.25),
    );
    final dive = Curves.easeInQuart.transform(
      _between(t, _diveStart, _diveEnd),
    );

    // O foco sai do meio do rosto e vai para dentro do olho.
    final fit = min(size.width * 0.82 / 760, size.height * 0.6 / 960);
    final scale =
        fit * (0.72 + 0.2 * appear + 0.1 * roar) * pow(26, dive).toDouble();
    final focus = Offset.lerp(_middle, _eye, min(1, dive * 6))!;
    final shake = 7 * _between(t, _roarAt, _roarAt + 0.1) * (1 - dive);

    final center = Offset(size.width / 2, size.height * 0.46);
    _renderAura(canvas, center, size, appear * 0.35 + ignite * 0.65);

    canvas
      ..save()
      ..translate(
        center.dx + sin(t * 97) * shake,
        center.dy + cos(t * 83) * shake,
      )
      ..scale(scale)
      ..translate(-focus.dx, -focus.dy);

    // Clareia ao surgir e de novo quando o fogo acende.
    final light = appear * (0.42 + 0.58 * ignite);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(
        Color.lerp(
          const Color(0xFF000000),
          Color.lerp(const Color(0xFF8FB4D8), const Color(0xFFFFFFFF), ignite),
          light,
        )!,
        BlendMode.modulate,
      );

    // Brilho na garganta, visto pela boca aberta.
    if (roar > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(455, 795 + 20 * roar),
          width: 130,
          height: 90 * roar,
        ),
        Paint()
          ..color = _blue.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 38),
      );
    }
    canvas
      ..save()
      ..translate(_hinge.dx, _hinge.dy)
      ..rotate(0.24 * roar)
      ..translate(-_hinge.dx, -_hinge.dy)
      ..drawImage(_jaw, Offset.zero, paint)
      ..restore()
      ..drawImage(_cranium, Offset.zero, paint);

    if (ignite > 0) {
      final power = ignite * (1 + 0.5 * roar);
      _renderFire(canvas, _farEye, 62, power * 0.9, t, 5);
      _renderFire(canvas, _eye, 84, power, t, 0);
    }
    canvas.restore();
  }

  /// Névoa azul que recorta a silhueta contra o fundo.
  void _renderAura(Canvas canvas, Offset center, Size size, double strength) {
    final reach = size.longestSide * 0.42;
    canvas.drawCircle(
      center,
      reach,
      Paint()
        ..shader = Gradient.radial(
          center,
          reach,
          [
            const Color(0xFF1E6FA8).withValues(alpha: 0.75 * strength),
            const Color(0xFF123A78).withValues(alpha: 0.4 * strength),
            const Color(0x00061020),
          ],
          [0, 0.5, 1],
        ),
    );
  }

  /// Fogo que nasce na órbita e sobe lambendo a testa.
  void _renderFire(
    Canvas canvas,
    Offset at,
    double radius,
    double power,
    double t,
    int seed,
  ) {
    canvas.drawCircle(
      at,
      radius * 1.5,
      Paint()
        ..color = _blue.withValues(alpha: 0.55 * min(1, power))
        ..blendMode = BlendMode.plus
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.6),
    );
    for (final (color, width, height, blur) in [
      (_deep, 1.0, 3.0, 12.0),
      (_blue, 0.84, 2.5, 6.0),
      (_pale, 0.6, 1.8, 3.0),
      (_core, 0.34, 1.0, 3.0),
    ]) {
      canvas.drawPath(
        _flame(at, radius * width, radius * height * power, t, seed),
        Paint()
          ..color = color.withValues(alpha: 0.9 * min(1, power))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    }
  }

  /// Base arredondada com três línguas que tremem.
  Path _flame(Offset at, double r, double height, double t, int seed) {
    double tip(int i) => 0.75 + 0.25 * sin(t * (13 + 4 * i) + i * 2.3 + seed);
    double sway(int i) => r * 0.22 * sin(t * (8 + 3 * i) + i + seed);
    final base = at.dy + r * 0.55;
    final low = at.dy - r * 0.35;
    return Path()
      ..moveTo(at.dx, base)
      ..quadraticBezierTo(at.dx - r, base, at.dx - r, at.dy)
      ..quadraticBezierTo(
        at.dx - r,
        at.dy - height * 0.3,
        at.dx - r * 0.75 + sway(0),
        at.dy - height * 0.62 * tip(0),
      )
      ..quadraticBezierTo(
        at.dx - r * 0.5,
        low - height * 0.2,
        at.dx - r * 0.32,
        low - height * 0.22,
      )
      ..quadraticBezierTo(
        at.dx - r * 0.2,
        at.dy - height * 0.7,
        at.dx + sway(1),
        at.dy - height * tip(1),
      )
      ..quadraticBezierTo(
        at.dx + r * 0.2,
        at.dy - height * 0.6,
        at.dx + r * 0.35,
        low - height * 0.18,
      )
      ..quadraticBezierTo(
        at.dx + r * 0.5,
        low - height * 0.2,
        at.dx + r * 0.72 + sway(2),
        at.dy - height * 0.55 * tip(2),
      )
      ..quadraticBezierTo(at.dx + r, at.dy - height * 0.25, at.dx + r, at.dy)
      ..quadraticBezierTo(at.dx + r, base, at.dx, base)
      ..close();
  }
}
