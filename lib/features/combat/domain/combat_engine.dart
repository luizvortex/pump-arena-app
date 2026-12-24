import 'dart:math';

import '../../pose/domain/exercise.dart';
import 'battle_rule.dart';
import 'enemy.dart';
import 'hunter_power.dart';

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
    this.stage = 0,
    this.hits = const [],
    this.combo = 0,
    this.healing = false,
  });

  final Enemy enemy;
  final double hp;

  /// Parte da vida em jogo; veja [Enemy.exercises].
  final int stage;
  final List<Hit> hits;

  /// Zera quando o usuário para.
  final int combo;

  final bool healing;

  /// O exercício que causa dano agora.
  Exercise get exercise => enemy.exercises[stage];

  bool get defeated => hp <= 0;
}

/// Converte repetições em dano. Os valores de equilíbrio ficam todos aqui.
class CombatEngine {
  CombatEngine(
    this.enemy, {
    this.power = const HunterPower(),
    this.rule,
    Random? random,
  }) : _random = random ?? Random(),
       _hp = enemy.hp;

  /// Amplitude máxima soma 140% ao dano base: a profundidade paga em todo
  /// golpe, e não na sorte do crítico.
  static const amplitudeBonus = 1.4;

  /// Raro de propósito: só a repetição bem funda chega perto de 15%.
  static const baseCritChance = 0.02;
  static const amplitudeCritChance = 0.13;
  static const critMultiplier = 2.0;

  /// +10% por repetição seguida, até +50%.
  static const comboStep = 0.1;
  static const maxComboBonus = 0.5;

  /// Parado além disso: zera o combo, o inimigo ataca e o chefe se cura.
  static const comboWindow = Duration(seconds: 5);

  final Enemy enemy;
  final HunterPower power;

  /// Nulo na luta comum.
  final BattleRule? rule;
  final Random _random;
  final List<Hit> _hits = [];
  double _hp;
  int _stage = 0;
  int _combo = 0;
  Duration _lastRep = Duration.zero;
  Duration _lastUpdate = Duration.zero;

  static double critChance(double amplitude, {double bonus = 0}) =>
      baseCritChance + amplitudeCritChance * amplitude * amplitude + bonus;

  /// Tempo parado que o Caçador aguenta sem consequência.
  Duration get window => (rule?.window ?? comboWindow) + power.comboBonus;

  static double damage({
    required Exercise exercise,
    required double amplitude,
    required int combo,
    required bool critical,
    double bonus = 0,
    double multiplier = critMultiplier,
  }) {
    final raw =
        exercise.damage *
        (1 + amplitudeBonus * amplitude) *
        (1 + min(maxComboBonus, comboStep * (combo - 1))) *
        (critical ? multiplier : 1) *
        (1 + bonus);
    return _round(raw);
  }

  /// Aplica uma repetição de [amplitude] (0 a 1).
  void attack(double amplitude, Duration timestamp) {
    if (_hp <= 0) return;
    _combo = _comboAt(timestamp);
    _lastRep = timestamp;
    if (amplitude < (rule?.minAmplitude ?? 0)) return;
    _combo++;
    final critical =
        _random.nextDouble() < critChance(amplitude, bonus: power.critBonus);
    final exercise = enemy.exercises[_stage];
    final hit = Hit(
      damage: damage(
        exercise: exercise,
        amplitude: amplitude,
        combo: _combo,
        critical: critical,
        bonus: power.damageBonusIn(exercise),
        multiplier: rule?.critMultiplier ?? critMultiplier,
      ),
      critical: critical,
      combo: _combo,
    );
    _hits.add(hit);
    _hp = max(0, _round(_hp - hit.damage));
    // Só avança: a cura não traz de volta o exercício anterior.
    final stages = enemy.exercises.length;
    final reached = ((1 - _hp / enemy.hp) * stages).floor();
    _stage = max(_stage, min(reached, stages - 1));
  }

  /// Traz o combo do inimigo anterior; a janela recomeça em [now].
  void resumeCombo(int combo, Duration now) {
    _combo = combo;
    _lastRep = now;
  }

  /// Avança o relógio: cura o chefe enquanto o usuário está parado.
  void update(Duration now) {
    if (_isHealing(now)) {
      final since = _lastUpdate > _lastRep + window
          ? _lastUpdate
          : _lastRep + window;
      final seconds = (now - since).inMicroseconds / 1e6;
      _hp = min(enemy.hp, _hp + enemy.idleRegen * seconds);
    }
    _lastUpdate = now;
  }

  bool _isHealing(Duration now) =>
      enemy.idleRegen > 0 &&
      _hits.isNotEmpty &&
      _hp > 0 &&
      _hp < enemy.hp &&
      now - _lastRep > window;

  int _comboAt(Duration timestamp) =>
      timestamp - _lastRep > window ? 0 : _combo;

  BattleState stateAt(Duration timestamp) => BattleState(
    enemy: enemy,
    hp: _hp,
    stage: _stage,
    hits: List.unmodifiable(_hits),
    combo: _comboAt(timestamp),
    healing: _isHealing(timestamp),
  );

  /// Uma casa decimal: o que aparece na tela é exatamente o que vale.
  static double _round(double value) => (value * 10).round() / 10;
}
