import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/dungeon/data/dungeon_progress_store.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_progress.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  const dungeon = Dungeon.cavernaDosGoblins;

  test('andar abre só depois do anterior', () {
    var progress = const DungeonProgress();
    expect(progress.isUnlocked(0), isTrue);
    expect(progress.isUnlocked(1), isFalse);

    progress = progress.advance(dungeon, 0, 3);
    expect(progress.defeatedIn(0), 3);
    expect(progress.isUnlocked(1), isFalse);

    progress = progress.advance(dungeon, 0, 5);
    expect(progress.isCleared(0), isTrue);
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.defeatedIn(0), 0);
  });

  test('repetir um andar vencido não abre outros', () {
    final progress = const DungeonProgress(cleared: 1).advance(dungeon, 0, 5);
    expect(progress.cleared, 1);
  });

  group('armazenamento', () {
    setUp(
      () => SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty(),
    );

    test('fecha e abre o app sem perder o progresso', () async {
      expect((await DungeonProgressStore().load(dungeon)).cleared, 0);
      await DungeonProgressStore().save(
        dungeon,
        const DungeonProgress(cleared: 2, defeated: {2: 4}),
      );
      final loaded = await DungeonProgressStore().load(dungeon);
      expect(loaded.cleared, 2);
      expect(loaded.defeatedIn(2), 4);
    });

    test('demonstração não mexe no progresso de verdade', () async {
      await DungeonProgressStore(
        scope: 'demonstracao',
      ).save(dungeon, const DungeonProgress(cleared: 5));
      expect((await DungeonProgressStore().load(dungeon)).cleared, 0);
    });

    test('valor fora do limite não quebra a tela', () async {
      await DungeonProgressStore().save(
        dungeon,
        const DungeonProgress(cleared: 99, defeated: {0: 99}),
      );
      final loaded = await DungeonProgressStore().load(dungeon);
      expect(loaded.cleared, dungeon.floors.length);
      expect(loaded.defeatedIn(0), dungeon.floors[0].enemies.length - 1);
    });
  });
}
