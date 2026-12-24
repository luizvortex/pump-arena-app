import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/combat/domain/battle_rule.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/dungeon/domain/daily_portal.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/heat_meter.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';

void main() {
  DateTime day(int i) => DateTime(2026, 12, 1 + i, 15);

  test('o mesmo dia dá sempre o mesmo portal', () {
    final a = DailyPortal.of(DateTime(2026, 12, 23, 0, 1));
    final b = DailyPortal.of(DateTime(2026, 12, 23, 23, 59));
    expect(a.rule, b.rule);
    expect(
      a.dungeon.floors.single.enemies.map((e) => e.name),
      b.dungeon.floors.single.enemies.map((e) => e.name),
    );
  });

  test('exercício e regra mudam de um dia para o outro', () {
    final combos = <(Exercise, BattleRule)>{};
    for (var i = 0; i < 12; i++) {
      final now = DailyPortal.of(day(i));
      final next = DailyPortal.of(day(i + 1));
      expect(next.exercise, isNot(now.exercise));
      expect(next.rule, isNot(now.rule));
      combos.add((now.exercise, now.rule));
    }
    expect(combos, hasLength(12));
  });

  test('sem chefe, e iguais nunca aparecem juntos', () {
    for (var i = 0; i < 60; i++) {
      final portal = DailyPortal.of(day(i));
      final enemies = portal.dungeon.floors.single.enemies;
      expect(enemies.any((e) => e.isBoss), isFalse);
      for (var j = 2; j < enemies.length; j++) {
        expect(enemies.sublist(j - 2, j + 1).toSet(), hasLength(3));
      }
      if (portal.rule == BattleRule.horde) {
        final groups = portal.dungeon.floors.single.rollGroups(0, Random(i));
        expect(groups.take(groups.length - 1), everyElement(3));
      }
    }
  });

  test('esforço parecido em todos os dias', () {
    for (var i = 0; i < 24; i++) {
      final portal = DailyPortal.of(day(i));
      var total = 0;
      const rounds = 30;
      for (var seed = 0; seed < rounds; seed++) {
        final run = DungeonRun(portal.dungeon, random: Random(seed));
        var ms = 0;
        while (!run.state.completed) {
          ms += 100;
          run.update(Duration(milliseconds: ms));
          if (ms % 3000 == 0 && run.acceptsReps) {
            run.attack(0.65);
            total++;
          }
        }
      }
      final reps = total / rounds;
      printOnFailure('$i ${portal.exercise} ${portal.rule} $reps');
      expect(reps, inInclusiveRange(18, 32));
    }
  });

  group('regras', () {
    CombatEngine engine(BattleRule? rule) =>
        CombatEngine(Enemy.chefeGoblin, rule: rule, random: Random(1));

    test('só golpe fundo: a rasa mantém o combo e não causa dano', () {
      final e = engine(BattleRule.depth)
        ..attack(0.7, const Duration(seconds: 1))
        ..attack(0.39, const Duration(seconds: 5));
      const at = Duration(seconds: 9);
      expect(e.stateAt(at).hits, hasLength(1));
      expect(e.stateAt(at).combo, 1);
      e.attack(0.4, at);
      expect(e.stateAt(at).hits.last.combo, 2);
    });

    test('só golpe fundo: pede mais que o comum, sem peito no chão', () {
      final needed = BattleRule.depth.minAmplitude;
      final limits = Exercise.pushUp.thresholds;
      expect(limits.amplitude(90), lessThan(needed));
      expect(limits.amplitude(75), lessThan(needed));
      expect(limits.amplitude(70), greaterThan(needed));
      // O mesmo ponto em que a tela acende o fogo.
      expect(needed, HeatMeter.goodAmplitude);
    });

    test('sem trégua: o tempo parado cai para 4 segundos', () {
      expect(engine(null).window, const Duration(seconds: 5));
      expect(engine(BattleRule.hurry).window, const Duration(seconds: 4));
    });

    test('crítico triplo', () {
      double damage(double multiplier) => CombatEngine.damage(
        exercise: Exercise.pushUp,
        amplitude: 1,
        combo: 1,
        critical: true,
        multiplier: multiplier,
      );
      expect(damage(BattleRule.critical.critMultiplier), damage(2) * 1.5);
    });
  });

  group('prêmio', () {
    Workout portal(int hour, {int of = 0}) => Workout(
      startedAt: DateTime(2026, 12, 1, hour),
      reps: const {},
      cleared: true,
      portal: Workout.dayOf(day(of)),
    );
    Workout floor(int minute) => Workout(
      startedAt: DateTime(2026, 12, 1, 8, minute),
      reps: const {},
      cleared: true,
    );
    int training(Progress p) => p.workouts.fold(0, (sum, w) => sum + w.xp);

    test('rende uma vez por portal, fora do limite de andares', () {
      var p = const Progress();
      for (var i = 0; i < 4; i++) {
        p = p.add(floor(i));
      }
      expect(training(p), 3 * Progress.xpPerFloor);
      final gold = p.gold;
      p = p.add(portal(10));
      expect(training(p), 3 * Progress.xpPerFloor + Progress.xpPerPortal);
      expect(p.gold - gold, Progress.goldPerPortal);
      final again = p.add(portal(11));
      expect(training(again), training(p));
    });

    test('o portal não gasta um dos três andares', () {
      var p = const Progress().add(portal(7));
      for (var i = 0; i < 3; i++) {
        p = p.add(floor(i));
      }
      expect(training(p), 3 * Progress.xpPerFloor + Progress.xpPerPortal);
    });

    test('quem vira a meia-noite lutando não perde o portal seguinte', () {
      final p = const Progress().add(portal(0, of: -1)).add(portal(9));
      expect(training(p), 2 * Progress.xpPerPortal);
    });

    test('o dia do portal fica guardado', () {
      final saved = Workout.fromJson(portal(9).toJson())!;
      expect(saved.portal, Workout.dayOf(day(0)));
      expect(Workout.fromJson(floor(0).toJson())!.portal, isNull);
    });
  });

  test('fecha à meia-noite', () {
    expect(
      DailyPortal.timeLeft(DateTime(2026, 12, 23, 21, 30)),
      const Duration(hours: 2, minutes: 30),
    );
  });
}
