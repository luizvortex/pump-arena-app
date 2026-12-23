import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';

void main() {
  const dungeon = Dungeon.cavernaDosGoblins;
  late DungeonRun run;
  late int ms;

  void open({int floor = 0, int startAt = 0}) {
    run = DungeonRun(dungeon, floorIndex: floor, startAt: startAt);
    ms = 5000; // o relógio da câmera não começa em zero
    run.update(Duration(milliseconds: ms));
  }

  void pass(Duration time) {
    for (final end = ms + time.inMilliseconds; ms < end;) {
      ms += 50;
      run.update(Duration(milliseconds: ms));
    }
  }

  void defeat() {
    while (run.state.phase == RunPhase.fighting) {
      pass(const Duration(seconds: 1));
      run.attack(1);
    }
  }

  for (final (dungeon, boss) in [
    (Dungeon.cavernaDosGoblins, Enemy.chefeGoblin),
    (Dungeon.criptaDosEsqueletos, Enemy.necromante),
    (Dungeon.covilDoSlime, Enemy.slimeRei),
  ]) {
    group(dungeon.name, () {
      test('andares ficam mais difíceis e só o último tem chefe', () {
        double hp(DungeonFloor f) => f.enemies.fold(0, (sum, e) => sum + e.hp);
        final floors = dungeon.floors;
        for (var i = 1; i < floors.length; i++) {
          expect(hp(floors[i]), greaterThan(hp(floors[i - 1])));
        }
        expect(floors.last.enemies.last, boss);
        expect(
          floors.expand((f) => f.enemies).where((e) => e.isBoss),
          hasLength(1),
        );
      });

      test('grupos: até três, classes diferentes, chefe sozinho', () {
        final random = Random(1);
        for (final floor in dungeon.floors) {
          final seen = <int>{};
          for (var i = 0; i < 500; i++) {
            final from = i % floor.enemies.length;
            var at = from;
            for (final size in floor.rollGroups(from, random)) {
              final group = floor.enemies.sublist(at, at + size);
              expect(group.toSet(), hasLength(size));
              expect(size == 1 || !group.any((e) => e.isBoss), isTrue);
              seen.add(size);
              at += size;
            }
            expect(at, floor.enemies.length);
          }
          expect(seen, {1, 2, 3});
        }
      });

      test('trio fica mais provável a cada andar', () {
        final chances = [for (final f in dungeon.floors) f.trioChance];
        for (var i = 1; i < chances.length; i++) {
          expect(chances[i], greaterThan(chances[i - 1]));
        }
      });
    });
  }

  test('os do grupo esperam em cena e assumem a frente em ordem', () {
    run = DungeonRun(dungeon, groups: [3, 2]);
    ms = 0;
    pass(DungeonRun.introTime);
    pass(const Duration(milliseconds: 100));
    for (final waiting in [2, 1, 0, 1, 0]) {
      expect(run.state.companions, hasLength(waiting));
      defeat();
      if (!run.state.completed) pass(DungeonRun.clearedTime);
    }
  });

  test('flexão durante a apresentação não conta', () {
    open();
    run.attack(1);
    expect(run.state.battle.hits, isEmpty);
    pass(DungeonRun.introTime);
    run.attack(1);
    expect(run.state.battle.hits, hasLength(1));
  });

  test(
    'flexão feita enquanto um cai atinge o próximo, sem quebrar o combo',
    () {
      open();
      pass(DungeonRun.introTime);
      defeat();
      final combo = run.state.battle.combo;
      expect(run.acceptsReps, isTrue);
      run.attack(1);
      pass(DungeonRun.clearedTime);
      expect(run.state.enemyIndex, 1);
      expect(run.state.battle.hits.single.combo, combo + 1);
    },
  );

  test('continua do inimigo em que parou', () {
    open(startAt: 3);
    expect(run.state.enemyIndex, 3);
    expect(run.state.defeated, 3);
  });

  test('vence todos os andares sem toque na tela', () {
    for (var floor = 0; floor < dungeon.floors.length; floor++) {
      open(floor: floor);
      var fallen = 0;
      while (!run.state.completed) {
        if (run.state.phase == RunPhase.fighting) {
          expect(run.state.battle.hp, run.state.enemy.hp);
          defeat();
          fallen++;
          expect(run.state.defeated, fallen);
        }
        pass(const Duration(milliseconds: 50));
      }
      expect(fallen, dungeon.floors[floor].enemies.length);
    }
  });

  test('chefe tem apresentação própria', () {
    open(floor: 4, startAt: 4);
    pass(DungeonRun.introTime);
    defeat();
    expect(run.acceptsReps, isFalse);
    pass(DungeonRun.clearedTime);
    expect(run.state.enemy, Enemy.chefeGoblin);
    expect(run.state.phase, RunPhase.intro);
  });

  group('chefe', () {
    late CombatEngine engine;
    double hpAt(double seconds) {
      final now = Duration(milliseconds: (seconds * 1000).round());
      engine.update(now);
      return engine.stateAt(now).hp;
    }

    setUp(() => engine = CombatEngine(Enemy.chefeGoblin));

    test('só se cura depois de 5 segundos parado, 2 por segundo', () {
      expect(hpAt(60), 60);
      engine.attack(1, const Duration(seconds: 60));
      final hurt = hpAt(60);
      expect(hpAt(65), hurt);
      expect(hpAt(66), closeTo(hurt + 2, 1e-6));
      expect(hpAt(66.5), closeTo(hurt + 3, 1e-6));
      expect(hpAt(100), 60);
    });

    test('avisa a contagem e para de curar ao voltar', () {
      engine.attack(0, const Duration(seconds: 1));
      expect(engine.stateAt(const Duration(seconds: 4)).idleSecondsLeft, 2);
      expect(engine.stateAt(const Duration(seconds: 7)).healing, isTrue);
      hpAt(7);
      engine.attack(0, const Duration(seconds: 7));
      expect(engine.stateAt(const Duration(seconds: 7)).healing, isFalse);
    });

    test('inimigo comum não se cura', () {
      engine = CombatEngine(Enemy.goblinBatedor)
        ..attack(0, const Duration(seconds: 1));
      final hurt = hpAt(1);
      expect(hpAt(60), hurt);
    });
  });

  test('chefe de dois exercícios: a metade da vida pede a troca', () {
    const boss = Dungeon(
      id: 't',
      name: 't',
      rank: 'D',
      reveal: DungeonReveal.skull,
      floors: [
        DungeonFloor(scene: '', trioChance: 0, enemies: [Enemy.necromante]),
      ],
    );
    run = DungeonRun(boss, random: Random(1));
    ms = 0;
    pass(Duration.zero);
    pass(DungeonRun.introTime);
    pass(const Duration(milliseconds: 100));
    expect(run.exercise, Exercise.sitUp);
    while (run.state.phase == RunPhase.fighting) {
      run.attack(1);
      pass(const Duration(seconds: 1));
    }
    expect(run.state.phase, RunPhase.switching);
    expect(run.exercise, Exercise.pushUp);
    expect(run.acceptsReps, isFalse);
    final hp = run.state.battle.hp;
    final combo = run.state.battle.hits.last.combo;
    // A troca não cura o chefe nem quebra o combo.
    pass(DungeonRun.switchTime);
    expect(run.state.phase, RunPhase.fighting);
    expect(run.state.battle.hp, hp);
    run.attack(1);
    expect(run.state.battle.hits.last.combo, combo + 1);
    // Curar acima da metade não traz o abdominal de volta.
    for (var i = 0; i < 60; i++) {
      pass(const Duration(seconds: 1));
    }
    expect(run.state.battle.hp, greaterThan(40));
    expect(run.exercise, Exercise.pushUp);
  });

  test('Slime Rei passa pelos três exercícios em ordem', () {
    run = DungeonRun(Dungeon.covilDoSlime, floorIndex: 4, startAt: 3);
    ms = 0;
    pass(DungeonRun.introTime);
    pass(const Duration(milliseconds: 100));
    final seen = <Exercise>[];
    while (run.state.phase != RunPhase.cleared) {
      if (seen.lastOrNull != run.exercise) seen.add(run.exercise);
      run.attack(1);
      pass(const Duration(seconds: 1));
    }
    expect(seen, Enemy.slimeRei.exercises);
  });
}
