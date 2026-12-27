import 'dart:math';

import '../../combat/domain/battle_rule.dart';
import '../../combat/domain/enemy.dart';
import '../../pose/domain/exercise.dart';
import '../../progress/domain/workout.dart';
import 'dungeon.dart';

/// O portal que se abre todo dia, igual para todos, com uma regra diferente.
/// Tudo sai da data: nada é sorteado de novo ao reabrir o app.
class DailyPortal {
  DailyPortal._(this.day, this.dungeon);

  factory DailyPortal.of(DateTime now) {
    final day = Workout.dayOf(now);
    final number = day.difference(DateTime.utc(2026)).inDays;
    // O exercício alterna, para o corpo descansar de um dia para o outro. Com
    // três temas e quatro regras, a combinação só se repete depois de 12 dias.
    final theme = _themes[number % _themes.length];
    final rule = BattleRule.values[number % BattleRule.values.length];
    return DailyPortal._(
      day,
      Dungeon(
        id: 'portal-do-dia',
        name: 'Portal do dia',
        rank: theme.rank,
        reveal: theme.reveal,
        rule: rule,
        day: day,
        floors: [
          DungeonFloor(
            scene: theme.floors.first.scene,
            trioChance: rule == BattleRule.horde ? 1 : 0.3,
            enemies: _draw(theme, rule, Random(number)),
          ),
        ],
      ),
    );
  }

  /// Só os três primeiros portais: os de depois não mostram os seus inimigos
  /// antes da hora, e o exercício alterna certinho.
  static const _themes = [
    Dungeon.cavernaDosGoblins,
    Dungeon.criptaDosEsqueletos,
    Dungeon.covilDoSlime,
  ];

  /// Vida somada dos inimigos, em golpes de força mínima do exercício do dia.
  /// Dá cerca de 25 repetições em qualquer tema.
  static const _toughness = 58;

  /// Dia do portal, sem hora.
  final DateTime day;

  /// Uma dungeon de um andar só.
  final Dungeon dungeon;

  BattleRule get rule => dungeon.rule!;
  Exercise get exercise => dungeon.floors.single.exercise;
  int get enemies => dungeon.floors.single.enemies.length;

  static List<Enemy> _draw(Dungeon theme, BattleRule rule, Random random) {
    final commons = [
      for (final e in {for (final f in theme.floors) ...f.enemies})
        if (!e.isBoss) rule == BattleRule.horde ? e.withHp(e.hp / 2) : e,
    ];
    final limit =
        commons.first.exercises.first.damage *
        _toughness *
        // O crítico triplo encurta a luta. Já na horda, cada inimigo a mais
        // desperdiça a sobra de um golpe.
        switch (rule) {
          BattleRule.critical => 1.07,
          BattleRule.horde => 0.85,
          _ => 1,
        };
    final drawn = <Enemy>[];
    var hp = 0.0;
    while (hp < limit) {
      // Diferente dos dois últimos: iguais nunca aparecem juntos.
      final recent = drawn.skip(max(0, drawn.length - 2));
      final options = [
        for (final e in commons)
          if (!recent.contains(e)) e,
      ];
      drawn.add(options[random.nextInt(options.length)]);
      hp += drawn.last.hp;
    }
    return drawn;
  }

  bool isOpenAt(DateTime now) => Workout.dayOf(now) == day;

  /// Quanto falta para fechar, à meia-noite do aparelho.
  static Duration timeLeft(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1).difference(now);
}
