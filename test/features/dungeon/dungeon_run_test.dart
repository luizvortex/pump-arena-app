import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';

void main() {
  late DungeonRun run;
  late int ms;

  setUp(() {
    run = DungeonRun(Dungeon.cavernaDosGoblins);
    ms = 5000; // o relógio da câmera não começa em zero
    run.update(Duration(milliseconds: ms));
  });

  void pass(int milliseconds) {
    for (final end = ms + milliseconds; ms < end;) {
      ms += 50;
      run.update(Duration(milliseconds: ms));
    }
  }

  void defeat() {
    while (run.acceptsReps) {
      pass(1000);
      run.attack(1);
    }
  }

  test('salas seguem o documento técnico', () {
    expect(
      [for (final r in run.dungeon.rooms) (r.enemy.name, r.enemy.hp)],
      [('Goblin Batedor', 12), ('Goblin Guerreiro', 18), ('Chefe Goblin', 40)],
    );
  });

  test('flexão durante a apresentação não conta', () {
    run.attack(1);
    expect(run.state.battle.hits, isEmpty);
    pass(DungeonRun.introTime.inMilliseconds);
    run.attack(1);
    expect(run.state.battle.hits, hasLength(1));
  });

  test('percorre as três salas e conclui sem toque na tela', () {
    for (var room = 0; room < 3; room++) {
      expect(run.state.roomIndex, room);
      expect(run.state.phase, RoomPhase.intro);
      expect(run.state.battle.hp, run.state.room.enemy.hp);
      pass(DungeonRun.introTime.inMilliseconds);
      defeat();
      expect(run.state.phase, RoomPhase.cleared);
      expect(run.state.completed, isFalse);
      pass(DungeonRun.clearedTime.inMilliseconds);
    }
    expect(run.state.completed, isTrue);
    expect(run.state.allHits.length, greaterThan(run.state.battle.hits.length));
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
      expect(hpAt(60), 40);
      engine.attack(1, const Duration(seconds: 60));
      final hurt = hpAt(60);
      expect(hpAt(65), hurt);
      expect(hpAt(66), closeTo(hurt + 2, 1e-6));
      expect(hpAt(66.5), closeTo(hurt + 3, 1e-6));
      expect(hpAt(100), 40);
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
}
