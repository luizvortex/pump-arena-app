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

  /// Três garras rasgam a tela.
  claws,

  /// Teia que se fecha e se rompe.
  web,

  /// Pancada que racha o chão em metal derretido.
  lava,

  /// Névoa com luzes que se acendem dentro.
  fog,

  /// Muro de pedra com runas, que se abre.
  stones,

  /// Chamas azuis de fantasma.
  ghosts,

  /// Sopro de fogo que varre a tela.
  fire,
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
    this.article = 'a',
    this.requires,
    this.rule,
    this.day,
  });

  /// Na ordem da campanha; a posição é a mesma de PortalPlace.
  static final all = [
    cavernaDosGoblins,
    criptaDosEsqueletos,
    covilDoSlime,
    tocaDaMatilha,
    ninhoDasAranhas,
    forjaDosOrcs,
    pantanoDasBruxas,
    ruinasDosGolens,
    casteloDosCaidos,
    covilDoDragao,
  ];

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
    article: 'o',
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

  static final tocaDaMatilha = Dungeon(
    id: 'toca-matilha',
    name: 'Toca da Matilha',
    article: 'a',
    rank: 'C',
    reveal: DungeonReveal.claws,
    requires: covilDoSlime,
    floors: _tower('matilha-cenario.webp', const [
      Enemy.loboDeGelo,
      Enemy.loboDeCristal,
      Enemy.cacadorDaMatilha,
    ], Enemy.loboAlfa),
  );

  static final ninhoDasAranhas = Dungeon(
    id: 'ninho-aranhas',
    name: 'Ninho das Aranhas',
    article: 'o',
    rank: 'B',
    reveal: DungeonReveal.web,
    requires: tocaDaMatilha,
    floors: _tower('aranhas-cenario.webp', const [
      Enemy.aranhaDaCaverna,
      Enemy.aranhaDeVeneno,
      Enemy.aranhaCouracada,
    ], Enemy.rainhaAranha),
  );

  static final forjaDosOrcs = Dungeon(
    id: 'forja-orcs',
    name: 'Forja dos Orcs',
    article: 'a',
    rank: 'B',
    reveal: DungeonReveal.lava,
    requires: ninhoDasAranhas,
    floors: _tower('orcs-cenario.webp', const [
      Enemy.orcAprendiz,
      Enemy.orcGuerreiro,
      Enemy.orcFundidor,
    ], Enemy.senhorDaForja),
  );

  static final pantanoDasBruxas = Dungeon(
    id: 'pantano-bruxas',
    name: 'Pântano das Bruxas',
    article: 'o',
    rank: 'A',
    reveal: DungeonReveal.fog,
    requires: forjaDosOrcs,
    floors: _tower('bruxas-cenario.webp', const [
      Enemy.sapoDoPantano,
      Enemy.bruxaDoPantano,
      Enemy.raizViva,
    ], Enemy.bruxaAncia),
  );

  static final ruinasDosGolens = Dungeon(
    id: 'ruinas-golens',
    name: 'Ruínas dos Golens',
    article: 'as',
    rank: 'A',
    reveal: DungeonReveal.stones,
    requires: pantanoDasBruxas,
    floors: _tower('golens-cenario.webp', const [
      Enemy.golemDePedra,
      Enemy.golemDeMusgo,
      Enemy.golemDeCristal,
    ], Enemy.golemColosso),
  );

  static final casteloDosCaidos = Dungeon(
    id: 'castelo-caidos',
    name: 'Castelo dos Cavaleiros Caídos',
    article: 'o',
    rank: 'S',
    reveal: DungeonReveal.ghosts,
    requires: ruinasDosGolens,
    floors: _tower('cavaleiros-cenario.webp', const [
      Enemy.cavaleiroCaido,
      Enemy.lanceiroCaido,
      Enemy.cavaleiroPesado,
    ], Enemy.reiCaido),
  );

  static final covilDoDragao = Dungeon(
    id: 'covil-dragao',
    name: 'Covil do Dragão',
    article: 'o',
    rank: 'S',
    reveal: DungeonReveal.fire,
    requires: casteloDosCaidos,
    floors: _tower('dragao-cenario.webp', const [
      Enemy.draco,
      Enemy.cultistaDoDragao,
      Enemy.guardiaoDourado,
    ], Enemy.dragaoAnciao),
  );

  /// Cinco andares de [scene], com três inimigos do mais fraco ao mais forte e
  /// o chefe no fim. O portal vem depois dos três primeiros, então os trios já
  /// começam mais comuns.
  static List<DungeonFloor> _tower(
    String scene,
    List<Enemy> enemies,
    Enemy boss,
  ) {
    final [a, b, c] = enemies;
    return [
      for (final (i, floor) in [
        [a, b, c, a],
        [b, a, c, b, a],
        [c, b, a, c, b],
        [a, c, b, a, c, b],
        [c, b, a, boss],
      ].indexed)
        DungeonFloor(scene: scene, trioChance: 0.2 + i * 0.05, enemies: floor),
    ];
  }

  /// Identifica o progresso salvo; não mudar.
  final String id;
  final String name;

  /// Para falar dela no meio de uma frase: "a", "o" ou "as".
  final String article;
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
