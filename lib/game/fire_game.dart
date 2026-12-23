import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';

/// Fogo em camadas, no traço de quadrinho das artes do jogo, com fundo
/// transparente. Envolve um círculo central, onde fica o contador.
class FireGame extends FlameGame {
  FireGame({Random? random}) : _random = random ?? Random();

  /// Raio do círculo que está em chamas.
  static const ringRadius = 104.0;

  /// Altura das línguas de fogo com a intensidade no máximo.
  static const _maxHeight = 104.0;

  static const _orange = [
    Color(0xFF8E1B00),
    Color(0xFFE64A00),
    Color(0xFFFF9A1F),
    Color(0xFFFFE07A),
  ];
  static const _blue = [
    Color(0xFF1B1E8F),
    Color(0xFF0A7BE0),
    Color(0xFF35C8FF),
    Color(0xFFE2FAFF),
  ];

  // Cada camada é menor e mais clara que a anterior.
  static const _layerScale = [1.0, 0.74, 0.48, 0.24];
  static const _tongues = 13;

  final Random _random;
  final List<_Ember> _embers = [];

  double _time = 0;
  double _target = 0;
  double _intensity = 0;
  double _flare = 0;
  double _fury = 0;
  double _pendingEmbers = 0;
  bool _furious = false;

  /// [intensity] de 0 a 1; [fury] troca para a chama azul.
  void setFire(double intensity, {required bool fury}) {
    _target = intensity;
    _furious = fury;
  }

  /// Labareda com faíscas, para marcar uma repetição.
  void burst(double strength) {
    _flare = strength;
    for (var i = 0; i < 10 + 30 * strength; i++) {
      final angle = _random.nextDouble() * 2 * pi;
      final speed = (0.4 + _random.nextDouble()) * (90 + 130 * strength);
      _embers.add(
        _Ember(
          position: Offset.fromDirection(angle, ringRadius),
          velocity: Offset.fromDirection(angle, speed) - const Offset(0, 50),
          radius: 1.5 + _random.nextDouble() * 2.5,
          life: 0.5 + _random.nextDouble() * 0.6,
        ),
      );
    }
  }

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  void update(double dt) {
    super.update(dt);
    // Depois de uma pausa o primeiro dt pode ser enorme.
    final step = min(dt, 0.05);
    _time += step;
    _intensity += (_target - _intensity) * min(1, step * 4);
    _fury += ((_furious ? 1 : 0) - _fury) * min(1, step * 4);
    _flare = max(0, _flare - step * 2);

    for (final e in _embers) {
      e.advance(step);
    }
    _embers.removeWhere((e) => e.age >= e.life);

    _pendingEmbers += step * 22 * _intensity;
    for (; _pendingEmbers >= 1; _pendingEmbers--) {
      final angle = -pi / 2 + (_random.nextDouble() * 2 - 1) * pi * 0.6;
      _embers.add(
        _Ember(
          position: Offset.fromDirection(angle, ringRadius + 8),
          velocity: Offset(
            (_random.nextDouble() - 0.5) * 30,
            -50 - _random.nextDouble() * 90,
          ),
          radius: 1 + _random.nextDouble() * 2,
          life: 0.8 + _random.nextDouble() * 0.8,
        ),
      );
    }
  }

  Color _color(int layer) => Color.lerp(_orange[layer], _blue[layer], _fury)!;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas
      ..save()
      ..translate(size.x / 2, size.y / 2);
    if (_intensity > 0.02) _renderFlames(canvas);

    final ember = _color(2);
    for (final e in _embers) {
      canvas.drawCircle(
        e.position,
        e.radius * (1 - 0.5 * e.age / e.life),
        Paint()..color = ember.withValues(alpha: 1 - e.age / e.life),
      );
    }
    canvas.restore();
  }

  void _renderFlames(Canvas canvas) {
    // Abaixo de 25% o fogo está se apagando: some junto com a altura.
    final alpha = min(1.0, _intensity * 4);
    final height =
        _maxHeight * (0.08 + 0.92 * _intensity) * (1 + 0.25 * _flare);

    canvas.drawCircle(
      const Offset(0, -10),
      ringRadius + height * 0.7,
      Paint()
        ..shader = Gradient.radial(
          const Offset(0, -10),
          ringRadius + height * 0.7,
          [
            _color(1).withValues(alpha: 0.55 * _intensity),
            _color(1).withValues(alpha: 0),
          ],
          [0.55, 1],
        ),
    );

    for (var layer = 0; layer < _layerScale.length; layer++) {
      canvas.drawPath(
        _flamePath(height * _layerScale[layer], layer),
        Paint()..color = _color(layer).withValues(alpha: alpha),
      );
    }
  }

  /// Contorno do círculo com línguas de fogo que sobem e balançam.
  Path _flamePath(double height, int layer) {
    // De baixo à esquerda, passando pelo topo, até embaixo à direita.
    const start = -pi * 1.32;
    const sweep = pi * 1.64;
    const slot = sweep / _tongues;
    final base = ringRadius + 5 - layer * 1.5;

    Offset at(double angle, [double extra = 0]) =>
        Offset.fromDirection(angle, base + extra);

    final path = Path()..moveTo(at(start).dx, at(start).dy);
    for (var i = 0; i < _tongues; i++) {
      final a0 = start + slot * i;
      final a1 = a0 + slot;
      final middle = (a0 + a1) / 2;

      // Ondas de períodos diferentes: cada língua tem seu próprio ritmo.
      final seed = i * 2.4 + layer * 0.35;
      final flicker =
          0.66 +
          0.22 * sin(_time * 7.3 + seed * 1.7) +
          0.16 * sin(_time * 12.1 + seed * 3.1);
      final variety = 0.72 + 0.38 * sin(i * 5.3).abs();
      // Mais alto em cima, baixinho na base do círculo.
      final upward = 0.32 + 0.68 * pow((1 - sin(middle)) / 2, 1.2);
      final h = height * flicker * variety * upward;

      final sway = sin(_time * 4.2 + seed) * h * 0.16;
      final outward = Offset.fromDirection(middle);
      final root = at(middle);
      final tip = root + outward * (h * 0.4) + Offset(sway, -h * 0.72);

      // Curvas em S: raiz larga que afina rápido e termina em ponta.
      final neck = Offset.lerp(root, tip, 0.5)!;
      final c0 = at(a0, h * 0.3), c1 = at(a1, h * 0.3), end = at(a1);
      path
        ..cubicTo(c0.dx, c0.dy, neck.dx - sway, neck.dy, tip.dx, tip.dy)
        ..cubicTo(neck.dx - sway, neck.dy, c1.dx, c1.dy, end.dx, end.dy);
    }
    // Fecha por baixo, acompanhando o círculo.
    return path
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: base),
        start + sweep,
        2 * pi - sweep,
        false,
      )
      ..close();
  }
}

class _Ember {
  _Ember({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.life,
  });

  Offset position;
  final Offset velocity;
  final double radius;
  final double life;
  double age = 0;

  void advance(double dt) {
    age += dt;
    position += velocity * dt;
  }
}
