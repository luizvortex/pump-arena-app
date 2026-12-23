import 'dart:math';

import '../../combat/domain/enemy.dart';

class DungeonFloor {
  const DungeonFloor({
    required this.scene,
    required this.trioChance,
    required this.enemies,
  });

  static const pairChance = 0.4;

  /// Arquivo em assets/game/scenes.
  final String scene;

  /// Chance de três inimigos aparecerem juntos; cresce a cada andar.
  final double trioChance;

  /// Na ordem em que são enfrentados. Mantenha classes diferentes em
  /// sequência: iguais nunca aparecem juntos.
  final List<Enemy> enemies;

  /// Sorteia quem aparece junto, a partir do inimigo [from]. Devolve o
  /// tamanho de cada grupo, de 1 a 3. O chefe vem sempre sozinho.
  List<int> rollGroups(int from, Random random) {
    final sizes = <int>[];
    for (var i = from; i < enemies.length; i += sizes.last) {
      final roll = random.nextDouble();
      final wanted = roll < trioChance
          ? 3
          : roll < trioChance + pairChance
          ? 2
          : 1;
      var size = 1;
      while (size < wanted && _fits(i, size)) {
        size++;
      }
      sizes.add(size);
    }
    return sizes;
  }

  /// O próximo pode se juntar aos [size] inimigos que começam em [start]?
  bool _fits(int start, int size) {
    final next = start + size;
    return next < enemies.length &&
        !enemies[start].isBoss &&
        !enemies[next].isBoss &&
        !enemies.sublist(start, next).contains(enemies[next]);
  }
}

class Dungeon {
  const Dungeon({
    required this.id,
    required this.name,
    required this.rank,
    required this.floors,
  });

  static const _cave = 'caverna-goblins.webp';

  static const cavernaDosGoblins = Dungeon(
    id: 'caverna-goblins',
    name: 'Caverna dos Goblins',
    rank: 'E',
    floors: [
      DungeonFloor(
        scene: _cave,
        trioChance: 0.1,
        enemies: [
          Enemy.goblinBatedor,
          Enemy.goblinDardo,
          Enemy.goblinArqueiro,
          Enemy.goblinBatedor,
          Enemy.goblinDardo,
        ],
      ),
      DungeonFloor(
        scene: _cave,
        trioChance: 0.15,
        enemies: [
          Enemy.goblinArqueiro,
          Enemy.goblinBatedor,
          Enemy.goblinDardo,
          Enemy.goblinArqueiro,
          Enemy.goblinGuerreiro,
        ],
      ),
      DungeonFloor(
        scene: _cave,
        trioChance: 0.2,
        enemies: [
          Enemy.goblinGuerreiro,
          Enemy.goblinAlquimista,
          Enemy.goblinArqueiro,
          Enemy.goblinGuerreiro,
          Enemy.goblinAlquimista,
        ],
      ),
      DungeonFloor(
        scene: _cave,
        trioChance: 0.25,
        enemies: [
          Enemy.goblinBerserker,
          Enemy.goblinTank,
          Enemy.goblinAlquimista,
          Enemy.goblinGuerreiro,
          Enemy.goblinBerserker,
          Enemy.goblinTank,
        ],
      ),
      DungeonFloor(
        scene: 'sala-goblin-boss.webp',
        trioChance: 0.3,
        enemies: [
          Enemy.goblinGuerreiro,
          Enemy.goblinBerserker,
          Enemy.goblinAlquimista,
          Enemy.goblinTank,
          Enemy.goblinBerserker,
          Enemy.chefeGoblin,
        ],
      ),
    ],
  );

  /// Identifica o progresso salvo; não mudar.
  final String id;
  final String name;
  final String rank;
  final List<DungeonFloor> floors;
}
