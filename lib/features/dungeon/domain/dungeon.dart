import '../../combat/domain/enemy.dart';

class Room {
  const Room({required this.enemy, required this.scene});

  final Enemy enemy;

  /// Arquivo em assets/game/scenes.
  final String scene;
}

class Dungeon {
  const Dungeon({required this.name, required this.rooms});

  static const cavernaDosGoblins = Dungeon(
    name: 'Caverna dos Goblins',
    rooms: [
      Room(enemy: Enemy.goblinBatedor, scene: 'caverna-goblins.webp'),
      Room(enemy: Enemy.goblinGuerreiro, scene: 'caverna-goblins.webp'),
      Room(enemy: Enemy.chefeGoblin, scene: 'sala-goblin-boss.webp'),
    ],
  );

  final String name;
  final List<Room> rooms;
}
