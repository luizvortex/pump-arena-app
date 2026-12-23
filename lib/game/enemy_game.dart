import 'dart:math';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

/// Inimigo e efeitos de golpe, com fundo transparente para ficar sobre o vídeo.
class EnemyGame extends FlameGame {
  EnemyGame({
    required this.sprite,
    this.mirrored = false,
    this.waiting = false,
    Random? random,
  }) : _random = random ?? Random();

  static const _hitTime = 0.45;
  static const _slashTime = 0.32;
  static const _deathTime = 1.4;
  static const _strikeTime = 0.55;

  static const _gold = Color(0xFFFFD54A);
  static const _heal = Color(0xFF9CF05A);
  static const _embers = [
    Color(0xFFFFE07A),
    Color(0xFFFF9A1F),
    Color(0xFFE64A00),
  ];

  static final _sprites = Images(prefix: 'assets/game/enemies/');

  final String sprite;
  final bool mirrored;

  /// Escurecido ao fundo, à espera da vez.
  bool waiting;

  /// Brilho verde enquanto o chefe recupera vida.
  bool healing = false;
  final Random _random;
  final List<_Spark> _sparks = [];
  final List<_Popup> _popups = [];

  Image? _image;
  double _time = 0;
  double _appear = 0;
  late double _shade = waiting ? 1 : 0;
  double _hitAge = _hitTime;
  bool _critical = false;
  double _slashAngle = 0;
  double? _deathAge;
  double _strikeAge = _strikeTime;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async => _image = await _sprites.load(sprite);

  /// Mostra um golpe. [label] é o dano já formatado.
  void hit(String label, {required bool critical, required bool lethal}) {
    _hitAge = 0;
    _critical = critical;
    _slashAngle = -0.5 + _random.nextDouble() * 0.35;
    _popups.add(
      _Popup(label, critical: critical, drift: _random.nextDouble() - 0.5),
    );
    _burst(critical ? 46 : 20, speed: critical ? 330 : 220);
    if (lethal) _deathAge = 0;
  }

  /// O inimigo avança e golpeia quem está do outro lado da tela.
  void strike() => _strikeAge = 0;

  void _burst(int count, {required double speed}) {
    final center = _spriteRect.center;
    for (var i = 0; i < count; i++) {
      _sparks.add(
        _Spark(
          position: center,
          velocity: Offset.fromDirection(
            _random.nextDouble() * 2 * pi,
            speed * (0.3 + 0.7 * _random.nextDouble()),
          ),
          color: _embers[_random.nextInt(_embers.length)],
          radius: 1.5 + _random.nextDouble() * 3,
          life: 0.35 + _random.nextDouble() * 0.45,
        ),
      );
    }
  }

  /// O inimigo ocupa a altura toda, com os pés perto da base.
  Rect get _spriteRect {
    final image = _image;
    final ratio = image == null ? 1.0 : image.width / image.height;
    final height = min(size.y * 0.94, size.x / ratio);
    return Rect.fromLTWH(
      (size.x - height * ratio) / 2,
      size.y * 0.97 - height,
      height * ratio,
      height,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = min(dt, 0.05);
    _time += step;
    if (_image != null) _appear = min(1, _appear + step * 2);
    _hitAge += step;
    _strikeAge += step;
    _shade = (_shade + (waiting ? 3 : -3) * step).clamp(0, 1);

    for (final s in _sparks) {
      s.advance(step);
    }
    _sparks.removeWhere((s) => s.age >= s.life);
    for (final p in _popups) {
      p.age += step;
    }
    _popups.removeWhere((p) => p.age >= p.life);

    if (healing && _random.nextDouble() < step * 26) _riseHeal();

    final death = _deathAge;
    if (death == null) return;
    _deathAge = death + step;
    if (death < _deathTime * 0.8) _shedEmbers(death / _deathTime);
  }

  void _riseHeal() {
    final rect = _spriteRect;
    _sparks.add(
      _Spark(
        position: Offset(
          rect.left + rect.width * (0.1 + 0.8 * _random.nextDouble()),
          rect.bottom - rect.height * 0.5 * _random.nextDouble(),
        ),
        velocity: Offset(0, -120 - _random.nextDouble() * 120),
        color: _heal,
        radius: 2 + _random.nextDouble() * 3,
        life: 0.8 + _random.nextDouble() * 0.6,
      ),
    );
  }

  /// Ao morrer o inimigo se desfaz em brasas, de cima para baixo.
  void _shedEmbers(double progress) {
    final rect = _spriteRect;
    for (var i = 0; i < 5; i++) {
      _sparks.add(
        _Spark(
          position: Offset(
            rect.left + rect.width * (0.2 + 0.6 * _random.nextDouble()),
            rect.top + rect.height * min(1, progress * 1.2),
          ),
          velocity: Offset(
            (_random.nextDouble() - 0.5) * 60,
            -40 - _random.nextDouble() * 90,
          ),
          color: _embers[_random.nextInt(_embers.length)],
          radius: 1.5 + _random.nextDouble() * 3,
          life: 0.6 + _random.nextDouble() * 0.6,
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final image = _image;
    if (image == null) return;
    final rect = _spriteRect;

    _renderEnemy(canvas, image, rect);
    if (_hitAge < _slashTime) {
      _renderSlash(canvas, rect, _slashAngle);
      if (_critical) _renderSlash(canvas, rect, pi - _slashAngle);
    }
    for (final s in _sparks) {
      canvas.drawCircle(
        s.position,
        s.radius * (1 - 0.6 * s.age / s.life),
        Paint()..color = s.color.withValues(alpha: 1 - s.age / s.life),
      );
    }
    for (final p in _popups) {
      p.render(canvas, rect);
    }
  }

  void _renderEnemy(Canvas canvas, Image image, Rect rect) {
    final death = min(1.0, (_deathAge ?? 0) / _deathTime);
    if (death >= 1) return;
    final hurt = max(0.0, 1 - _hitAge / _hitTime);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rect.center.dx, rect.bottom - rect.height * 0.02),
        width: rect.width * 0.8,
        height: rect.height * 0.09,
      ),
      Paint()
        ..color = const Color(
          0xFF000000,
        ).withValues(alpha: 0.6 * _appear * (1 - death))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final force = _critical ? 1.7 : 1.0;
    final shake = sin(_hitAge * 75) * hurt * hurt * 9 * force;
    final breath = sin(_time * 2.6);
    // Entra correndo pela lateral.
    final entrance = pow(1 - _appear, 3) * size.x * 0.55;
    // Recua um pouco, salta para a frente e volta.
    final strike = min(1.0, _strikeAge / _strikeTime);
    final lunge = strike < 0.25
        ? -0.06 * sin(strike / 0.25 * pi)
        : 0.32 * sin((strike - 0.25) / 0.75 * pi);
    canvas
      ..save()
      // Tudo gira e estica a partir dos pés.
      ..translate(rect.center.dx + shake + entrance, rect.bottom)
      ..rotate(0.09 * hurt * force + 0.12 * death)
      ..scale(
        1 - 0.008 * breath + 0.05 * hurt,
        1 + 0.014 * breath - 0.07 * hurt * force,
      )
      ..scale((mirrored ? -1 : 1) * (1 + lunge), 1 + lunge)
      ..translate(-rect.center.dx, -rect.bottom);

    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = const Color(0xFFFFFFFF).withValues(alpha: _appear);
    if (_hitAge < 0.12) {
      paint.colorFilter = const ColorFilter.mode(
        Color(0xD9FFFFFF),
        BlendMode.srcATop,
      );
    } else if (hurt > 0) {
      paint.colorFilter = ColorFilter.mode(
        const Color(0xFFFF3D1F).withValues(alpha: 0.45 * hurt),
        BlendMode.srcATop,
      );
    } else if (healing) {
      paint.colorFilter = ColorFilter.mode(
        _heal.withValues(alpha: 0.24 + 0.12 * sin(_time * 7)),
        BlendMode.srcATop,
      );
    } else if (_shade > 0) {
      paint.colorFilter = ColorFilter.mode(
        const Color(0xFF0B1416).withValues(alpha: 0.5 * _shade),
        BlendMode.srcATop,
      );
    }

    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    if (death > 0) {
      // Apaga de cima para baixo, com a borda em brasa.
      canvas.saveLayer(rect.inflate(20), Paint());
      canvas.drawImageRect(image, source, rect, paint);
      final edge = death * 1.25;
      canvas.drawRect(
        rect.inflate(20),
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            const [Color(0x00000000), Color(0xFF000000)],
            [max(0, edge - 0.2), min(1, max(0.001, edge))],
          ),
      );
      canvas.restore();
    } else {
      canvas.drawImageRect(image, source, rect, paint);
    }
    canvas.restore();
  }

  /// Corte em forma de lua, no traço das artes.
  void _renderSlash(Canvas canvas, Rect rect, double angle) {
    final t = _hitAge / _slashTime;
    final reach = _SlashShape(t);
    final length = rect.height * (_critical ? 1.15 : 0.95) * reach.grow;
    final width = rect.height * (_critical ? 0.12 : 0.085) * reach.thin;

    Path crescent(double scale) => Path()
      ..moveTo(-length / 2, 0)
      ..quadraticBezierTo(0, -width * (1 + scale), length / 2, 0)
      ..quadraticBezierTo(0, -width * (1 - scale), -length / 2, 0)
      ..close();

    canvas
      ..save()
      ..translate(rect.center.dx, rect.center.dy)
      ..rotate(angle)
      ..drawPath(
        crescent(1.6),
        Paint()
          ..color = _embers[2]
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawPath(crescent(1.1), Paint()..color = _critical ? _gold : _embers[1])
      ..drawPath(crescent(0.55), Paint()..color = const Color(0xFFFFFFFF))
      ..restore();
  }
}

/// Curvas do corte: cresce rápido e afina até sumir.
class _SlashShape {
  _SlashShape(double t) : grow = 1 - pow(1 - t, 4).toDouble(), thin = 1 - t * t;

  final double grow;
  final double thin;
}

class _Spark {
  _Spark({
    required this.position,
    required this.velocity,
    required this.color,
    required this.radius,
    required this.life,
  });

  Offset position;
  Offset velocity;
  final Color color;
  final double radius;
  final double life;
  double age = 0;

  void advance(double dt) {
    age += dt;
    position += velocity * dt;
    velocity *= 1 - 2.5 * dt;
  }
}

/// Número de dano que salta do inimigo.
class _Popup {
  _Popup(String label, {required this.critical, required this.drift}) {
    final size = critical ? 68.0 : 48.0;
    _fill = _text(label, size, Paint()..color = _color);
    _outline = _text(label, size, _outlinePaint(9));
    if (critical) {
      _titleFill = _text('CRÍTICO!', 28, Paint()..color = _color);
      _titleOutline = _text('CRÍTICO!', 28, _outlinePaint(7));
    }
  }

  final bool critical;
  final double drift;
  double age = 0;

  late final TextPainter _fill, _outline;
  TextPainter? _titleFill, _titleOutline;

  double get life => critical ? 1.5 : 1.1;
  Color get _color => critical ? EnemyGame._gold : const Color(0xFFFFFFFF);

  static Paint _outlinePaint(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width
    ..color = const Color(0xFF2A0A00);

  static TextPainter _text(String text, double size, Paint paint) =>
      TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'BarlowCondensed_800italic',
            fontSize: size,
            fontWeight: FontWeight.bold,
            foreground: paint,
          ),
        ),
      )..layout();

  void render(Canvas canvas, Rect enemy) {
    final t = age / life;
    // Salta grande, assenta e sobe devagar.
    final pop = age < 0.12
        ? 0.4 + age / 0.12 * 0.9
        : 1.3 - min(0.3, (age - 0.12) * 2.5);
    final fade = t < 0.7 ? 1.0 : 1 - (t - 0.7) / 0.3;

    canvas
      ..save()
      ..translate(
        enemy.center.dx + enemy.width * (0.3 + 0.1 * drift),
        enemy.top + enemy.height * (0.34 - 0.2 * t),
      )
      ..scale(pop);
    final bounds = Rect.fromCenter(
      center: Offset.zero,
      width: 320,
      height: 200,
    );
    canvas.saveLayer(
      bounds,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: fade),
    );
    _paint(canvas, _outline, _fill, 0);
    final titleOutline = _titleOutline, titleFill = _titleFill;
    if (titleOutline != null && titleFill != null) {
      _paint(canvas, titleOutline, titleFill, -48);
    }
    canvas
      ..restore()
      ..restore();
  }

  static void _paint(
    Canvas canvas,
    TextPainter outline,
    TextPainter fill,
    double y,
  ) {
    final offset = Offset(-fill.width / 2, y - fill.height / 2);
    outline.paint(canvas, offset);
    fill.paint(canvas, offset);
  }
}
