import 'dart:math';

import 'enemy.dart';

/// Um golpe dado por uma repetição.
class Hit {
  const Hit({
    required this.damage,
    required this.critical,
    required this.combo,
  });

  final double damage;
  final bool critical;

  /// Repetições seguidas até este golpe, contando com ele.
  final int combo;
}

/// Situação da luta em um instante.
class BattleState {
  const BattleState({
    required this.enemy,
    required this.hp,
    this.hits = const [],
    this.combo = 0,
  });

  final Enemy enemy;
  final double hp;
  final List<Hit> hits;

  /// Zera quando o usuário para.
  final int combo;

  bool get defeated => hp <= 0;
}

/// Converte repetições em dano. Os valores de equilíbrio ficam todos aqui.
class CombatEngine {
  CombatEngine(this.enemy, {Random? random})
    : _random = random ?? Random(),
      _hp = enemy.hp;

  static const pushUpDamage = 3.0;

  /// Amplitude máxima dobra o dano base.
  static const amplitudeBonus = 1.0;

  static const baseCritChance = 0.05;
  static const amplitudeCritChance = 0.35;
  static const critMultiplier = 2.0;

  /// +10% por repetição seguida, até +50%.
  static const comboStep = 0.1;
  static const maxComboBonus = 0.5;
  static const comboWindow = Duration(seconds: 5);

  final Enemy enemy;
  final Random _random;
  final List<Hit> _hits = [];
  double _hp;
  int _combo = 0;
  Duration _lastRep = Duration.zero;

  static double critChance(double amplitude) =>
      baseCritChance + amplitudeCritChance * amplitude;

  static double damage({
    required double amplitude,
    required int combo,
    required bool critical,
  }) {
    final raw =
        pushUpDamage *
        (1 + amplitudeBonus * amplitude) *
        (1 + min(maxComboBonus, comboStep * (combo - 1))) *
        (critical ? critMultiplier : 1);
    return _round(raw);
  }

  /// Aplica uma repetição de [amplitude] (0 a 1).
  void attack(double amplitude, Duration timestamp) {
    if (_hp <= 0) return;
    _combo = _comboAt(timestamp) + 1;
    _lastRep = timestamp;
    final critical = _random.nextDouble() < critChance(amplitude);
    final hit = Hit(
      damage: damage(amplitude: amplitude, combo: _combo, critical: critical),
      critical: critical,
      combo: _combo,
    );
    _hits.add(hit);
    _hp = max(0, _round(_hp - hit.damage));
  }

  int _comboAt(Duration timestamp) =>
      timestamp - _lastRep > comboWindow ? 0 : _combo;

  BattleState stateAt(Duration timestamp) => BattleState(
    enemy: enemy,
    hp: _hp,
    hits: List.unmodifiable(_hits),
    combo: _comboAt(timestamp),
  );

  /// Uma casa decimal: o que aparece na tela é exatamente o que vale.
  static double _round(double value) => (value * 10).round() / 10;
}
