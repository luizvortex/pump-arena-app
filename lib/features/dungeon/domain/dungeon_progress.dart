import 'dungeon.dart';

/// Até onde o jogador chegou em uma dungeon.
class DungeonProgress {
  const DungeonProgress({this.cleared = 0, this.defeated = const {}});

  /// Andares vencidos, sempre em sequência.
  final int cleared;

  /// Inimigos já derrotados nos níveis em andamento, por índice.
  final Map<int, int> defeated;

  bool conquers(Dungeon dungeon) => cleared >= dungeon.floors.length;
  bool isUnlocked(int floor) => floor <= cleared;
  bool isCleared(int floor) => floor < cleared;
  int defeatedIn(int floor) => defeated[floor] ?? 0;

  /// Registra que [count] inimigos do andar caíram. Ao completar, o próximo
  /// andar abre e este volta ao começo, para poder ser repetido.
  DungeonProgress advance(Dungeon dungeon, int floor, int count) {
    final done = count >= dungeon.floors[floor].enemies.length;
    return DungeonProgress(
      cleared: done && floor == cleared ? cleared + 1 : cleared,
      defeated: {...defeated, floor: done ? 0 : count},
    );
  }
}
