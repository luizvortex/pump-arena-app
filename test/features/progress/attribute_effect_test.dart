import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/combat/domain/hunter_power.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/domain/attribute.dart';
import 'package:pump_arena/features/progress/domain/attribute_effect.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';

/// Repetições de [amplitude] para derrubar todos da dungeon, em média.
double repsForCave(
  HunterPower power, [
  Dungeon dungeon = Dungeon.cavernaDosGoblins,
  double amplitude = 0.6,
]) {
  const rounds = 300;
  var reps = 0;
  for (var seed = 0; seed < rounds; seed++) {
    final random = Random(seed);
    var clock = Duration.zero;
    var combo = 0;
    for (final floor in dungeon.floors) {
      for (final enemy in floor.enemies) {
        final engine = CombatEngine(enemy, power: power, random: random)
          ..resumeCombo(combo, clock);
        while (!engine.stateAt(clock).defeated) {
          clock += const Duration(seconds: 2);
          engine.attack(amplitude, clock);
          reps++;
        }
        combo = engine.stateAt(clock).combo;
      }
      combo = 0;
    }
  }
  return reps / rounds;
}

HunterPower powerWith(int points) => HunterPower(
  damageBonus: AttributeEffect.damage(points),
  critBonus: AttributeEffect.crit(points),
);

void main() {
  test('cada ponto ajuda um pouco menos que o anterior', () {
    expect(AttributeEffect.damage(0), 0);
    expect(AttributeEffect.damage(30), closeTo(0.0333, 1e-4));
    expect(AttributeEffect.damage(150), closeTo(0.10, 1e-9));
    expect(AttributeEffect.damage(100000), lessThan(0.20));
    for (var n = 1; n < 300; n++) {
      final gain = AttributeEffect.damage(n + 1) - AttributeEffect.damage(n);
      final before = AttributeEffect.damage(n) - AttributeEffect.damage(n - 1);
      expect(gain, allOf(greaterThan(0), lessThan(before)));
    }
  });

  test('a repetição continua mandando', () {
    final none = repsForCave(const HunterPower());
    final some = repsForCave(powerWith(30));
    final many = repsForCave(powerWith(150));
    printOnFailure('repetições: $none, $some, $many');
    expect(some, lessThan(none));
    expect(many, lessThan(some));
    // Nem com muito tempo de jogo dá para pular o treino.
    expect(many / none, greaterThan(0.85));

    // Ir mais fundo vale mais que qualquer força.
    double damage(double amplitude, double bonus) => CombatEngine.damage(
      exercise: Exercise.pushUp,
      amplitude: amplitude,
      combo: 1,
      critical: false,
      bonus: bonus,
    );
    expect(damage(0.8, 0), greaterThan(damage(0.4, AttributeEffect.maxDamage)));
  });

  test('cada dungeon pede o treino planejado: rasa, média e funda', () {
    for (final (dungeon, expected) in [
      (Dungeon.cavernaDosGoblins, [95, 76, 62]),
      (Dungeon.criptaDosEsqueletos, [136, 102, 80]),
      (Dungeon.covilDoSlime, [182, 136, 104]),
      (Dungeon.tocaDaMatilha, [177, 138, 102]),
      (Dungeon.ninhoDasAranhas, [196, 149, 117]),
      (Dungeon.forjaDosOrcs, [203, 156, 123]),
      (Dungeon.pantanoDasBruxas, [203, 154, 127]),
      (Dungeon.ruinasDosGolens, [213, 165, 125]),
      (Dungeon.casteloDosCaidos, [219, 170, 129]),
      (Dungeon.covilDoDragao, [218, 168, 128]),
    ]) {
      for (final (i, amplitude) in [0.3, 0.6, 0.95].indexed) {
        expect(
          repsForCave(const HunterPower(), dungeon, amplitude),
          closeTo(expected[i], 3),
          reason: '${dungeon.name} a $amplitude',
        );
      }
    }
  });

  test('o valor inicial da classe não dá vantagem', () {
    final power = AttributeEffect.of(const Progress());
    expect(power.damageBonus, 0);
    expect(power.critBonus, 0);
    expect(power.comboBonus, Duration.zero);
    expect(power.defense, 0);
    expect(power.healthBonus, 0);
  });

  group('bônus da classe', () {
    HunterPower of(HunterClass c) =>
        AttributeEffect.of(const Progress(), hunterClass: c);

    test('vale só no exercício dela, e o mesmo para todas', () {
      for (final c in HunterClass.values) {
        for (final e in Exercise.values) {
          expect(of(c).damageBonusIn(e), e == c.specialty ? 0.05 : 0);
        }
      }
      expect(HunterClass.warrior.bonus, '+5% de dano em flexões');
      // Cada exercício tem a sua classe.
      expect({
        for (final c in HunterClass.values) c.specialty,
      }, Exercise.values.toSet());
    });

    test('soma com a Força e chega ao golpe', () {
      double hit(HunterClass c) {
        final engine = CombatEngine(
          Enemy.chefeGoblin,
          power: AttributeEffect.of(
            const Progress(spent: {Attribute.strength: 150}),
            hunterClass: c,
          ),
          random: Random(1),
        )..attack(1, Duration.zero);
        final h = engine.stateAt(Duration.zero).hits.single;
        return h.damage / (h.critical ? 2 : 1);
      }

      // Flexão no máximo: 7,2; com Força +10%, 7,9; e +5% da classe, 8,3.
      expect(hit(HunterClass.monk), closeTo(7.9, 1e-9));
      expect(hit(HunterClass.warrior), closeTo(8.3, 1e-9));
    });

    test('nenhuma classe pula o treino', () {
      for (final dungeon in Dungeon.all) {
        final none = repsForCave(const HunterPower(), dungeon);
        for (final c in HunterClass.values) {
          final reps = repsForCave(of(c), dungeon);
          expect(reps / none, inInclusiveRange(0.93, 1.0));
        }
      }
    });
  });

  test('os pontos chegam à luta', () {
    final power = AttributeEffect.of(
      const Progress(
        spent: {
          Attribute.strength: 150,
          Attribute.focus: 150,
          Attribute.agility: 150,
        },
      ),
    );
    expect(power.critBonus, closeTo(0.025, 1e-9));
    expect(power.comboBonus, const Duration(seconds: 1));

    // 1ª repetição: 3 × 1,7 = 5,1; com +10%, 5,6 (arredondado).
    final engine = CombatEngine(
      Enemy.chefeGoblin,
      power: power,
      random: Random(1),
    )..attack(0.5, Duration.zero);
    final hit = engine.stateAt(Duration.zero).hits.single;
    expect(hit.damage / (hit.critical ? 2 : 1), closeTo(5.61, 0.051));

    // O combo aguenta 6 s em vez de 5.
    expect(engine.stateAt(const Duration(milliseconds: 5900)).combo, 1);
    expect(engine.stateAt(const Duration(milliseconds: 6100)).combo, 0);
  });

  test('o efeito aparece por extenso', () {
    expect(AttributeEffect.describe(Attribute.strength, 3), '+0,39% de dano');
    expect(AttributeEffect.describe(Attribute.agility, 3), '+0,04 s de combo');
    expect(AttributeEffect.describe(Attribute.focus, 3), '+0,10% de crítico');
    expect(
      AttributeEffect.describe(Attribute.endurance, 3),
      '+0,39% de defesa',
    );
    expect(AttributeEffect.describe(Attribute.vitality, 3), '+0,4 de vida');
  });
}
