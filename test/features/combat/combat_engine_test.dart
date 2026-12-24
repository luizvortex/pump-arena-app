import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';

void main() {
  const boss = Enemy(name: 'Teste', sprite: '', hp: 100000, attack: 1);

  double damage(double amplitude, {int combo = 1, bool critical = false}) =>
      CombatEngine.damage(
        exercise: Exercise.pushUp,
        amplitude: amplitude,
        combo: combo,
        critical: critical,
      );

  test('regra combinada: dano 3 a 7,2 e crítico de 2% a 15%', () {
    expect([damage(0), damage(0.5), damage(1)], [3, 5.1, 7.2]);
    expect(CombatEngine.critChance(0), closeTo(0.02, 1e-9));
    expect(CombatEngine.critChance(0.5), closeTo(0.0525, 1e-9));
    expect(CombatEngine.critChance(1), closeTo(0.15, 1e-9));
    expect(damage(1, critical: true), 14.4);
  });

  test('combo soma 10% por flexão, até 50%', () {
    expect(damage(1, combo: 2), 7.9);
    expect(damage(1, combo: 6), 10.8);
    expect(damage(1, combo: 20), 10.8);
  });

  test('combo zera depois de 5 segundos parado', () {
    final engine = CombatEngine(boss);
    engine.attack(1, const Duration(seconds: 1));
    engine.attack(1, const Duration(seconds: 6));
    expect(engine.stateAt(const Duration(seconds: 11)).combo, 2);
    expect(engine.stateAt(const Duration(milliseconds: 11001)).combo, 0);
    engine.attack(1, const Duration(seconds: 12));
    expect(engine.stateAt(const Duration(seconds: 12)).hits.last.combo, 1);
  });

  test('críticos saem na proporção certa', () {
    final engine = CombatEngine(boss, random: Random(1));
    for (var i = 0; i < 4000; i++) {
      engine.attack(1, Duration.zero);
    }
    final hits = engine.stateAt(Duration.zero).hits;
    expect(
      hits.where((h) => h.critical).length / hits.length,
      closeTo(0.15, 0.02),
    );
  });

  test('vida não passa de zero e golpe em inimigo caído não conta', () {
    final engine = CombatEngine(Enemy.goblinBatedor);
    for (var i = 0; i < 10; i++) {
      engine.attack(1, Duration(seconds: i));
    }
    final state = engine.stateAt(const Duration(seconds: 10));
    expect(state.hp, 0);
    expect(state.defeated, isTrue);
    expect(state.hits.length, lessThanOrEqualTo(2));
  });
}
