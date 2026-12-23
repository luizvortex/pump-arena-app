import 'dart:math';

import 'hunter_power.dart';

/// Vida do Caçador durante um andar. Começa sempre cheia.
class HunterHealth {
  const HunterHealth({required this.current, required this.max});

  HunterHealth.full(HunterPower power)
    : this(current: base + power.healthBonus, max: base + power.healthBonus);

  static const base = 100.0;

  /// Devolvido a cada inimigo derrotado.
  static const breath = 10.0;

  final double current;
  final double max;

  bool get isEmpty => current <= 0;
  bool get isLow => current <= max * 0.3;

  HunterHealth hurt(double damage) => _with(current - damage);
  HunterHealth rest() => _with(current + breath);

  /// Uma casa decimal: o que aparece na tela é exatamente o que vale.
  HunterHealth _with(double value) => HunterHealth(
    current: (min(max, value < 0 ? 0.0 : value) * 10).round() / 10,
    max: max,
  );
}
