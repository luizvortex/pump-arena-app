import 'dart:math';

import '../../combat/domain/battle_rule.dart';
import '../../combat/domain/enemy.dart';
import '../../pose/domain/exercise.dart';

/// O que aparece na abertura depois do portal. Cada dungeon tem o seu.
enum DungeonReveal {
  /// Olhos que se acendem no escuro.
  eyes,

  /// Caveira em chamas que engole a câmera.
  skull,

  /// Slime que salta e estoura na tela.
  slime,
}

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

  /// O exercício com que o andar começa.
  Exercise get exercise => enemies.first.exercises.first;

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
    required this.reveal,
    required this.floors,
    this.requires,
    this.rule,
    this.day,
  });

  static const all = [cavernaDosGoblins, criptaDosEsqueletos, covilDoSlime];

  static const _crypt = 'cripta-esqueletos.webp';
  static const _mine = 'caverna-slimes.webp';
  static const _cave = 'caverna-goblins.webp';

  static const cavernaDosGoblins = Dungeon(
    id: 'caverna-goblins',
    name: 'Caverna dos Goblins',
    rank: 'E',
    reveal: DungeonReveal.eyes,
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

  static const criptaDosEsqueletos = Dungeon(
    id: 'cripta-esqueletos',
    name: 'Cripta dos Esqueletos',
    rank: 'D',
    reveal: DungeonReveal.skull,
    requires: cavernaDosGoblins,
    floors: [
      DungeonFloor(
        scene: _crypt,
        trioChance: 0.15,
        enemies: [
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoSoldado,
          Enemy.esqueletoMago,
          Enemy.esqueletoArqueiro,
        ],
      ),
      DungeonFloor(
        scene: _crypt,
        trioChance: 0.2,
        enemies: [
          Enemy.esqueletoSoldado,
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoMago,
          Enemy.esqueletoSoldado,
          Enemy.esqueletoArqueiro,
        ],
      ),
      DungeonFloor(
        scene: _crypt,
        trioChance: 0.25,
        enemies: [
          Enemy.esqueletoMago,
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoSoldado,
          Enemy.esqueletoMago,
          Enemy.esqueletoSoldado,
        ],
      ),
      DungeonFloor(
        scene: _crypt,
        trioChance: 0.3,
        enemies: [
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoMago,
          Enemy.esqueletoSoldado,
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoMago,
          Enemy.esqueletoSoldado,
        ],
      ),
      DungeonFloor(
        scene: 'sala-esqueleto-boss.webp',
        trioChance: 0.35,
        enemies: [
          Enemy.esqueletoSoldado,
          Enemy.esqueletoMago,
          Enemy.esqueletoArqueiro,
          Enemy.esqueletoSoldado,
          Enemy.necromante,
        ],
      ),
    ],
  );

  static const covilDoSlime = Dungeon(
    id: 'covil-slime',
    name: 'Covil do Slime Gigante',
    rank: 'C',
    reveal: DungeonReveal.slime,
    requires: criptaDosEsqueletos,
    floors: [
      DungeonFloor(
        scene: _mine,
        trioChance: 0.2,
        enemies: [
          Enemy.slime,
          Enemy.slimeDuplo,
          Enemy.slimeEspinhos,
          Enemy.slime,
        ],
      ),
      DungeonFloor(
        scene: _mine,
        trioChance: 0.25,
        enemies: [
          Enemy.slimeDuplo,
          Enemy.slime,
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
          Enemy.slime,
        ],
      ),
      DungeonFloor(
        scene: _mine,
        trioChance: 0.3,
        enemies: [
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
          Enemy.slime,
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
        ],
      ),
      DungeonFloor(
        scene: _mine,
        trioChance: 0.35,
        enemies: [
          Enemy.slime,
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
          Enemy.slime,
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
        ],
      ),
      DungeonFloor(
        scene: 'sala-slime-boss.webp',
        trioChance: 0.4,
        enemies: [
          Enemy.slimeEspinhos,
          Enemy.slimeDuplo,
          Enemy.slime,
          Enemy.slimeRei,
        ],
      ),
    ],
  );

  /// Identifica o progresso salvo; não mudar.
  final String id;
  final String name;
  final String rank;
  final DungeonReveal reveal;
  final List<DungeonFloor> floors;

  /// Precisa ser conquistada antes; nulo se já começa aberta.
  final Dungeon? requires;

  /// Regra diferente; nulo nas dungeons comuns.
  final BattleRule? rule;

  /// Dia do portal; nulo nas dungeons comuns.
  final DateTime? day;

  bool get isDaily => day != null;
}
