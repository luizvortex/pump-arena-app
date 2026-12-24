import 'dart:math';

import '../../duel/domain/duel.dart';

/// Prêmio de uma etapa.
enum StagePrize {
  coins('50 de ouro'),
  chest('Baú de etapa'),
  bigChest('Baú de etapa maior'),
  manyCoins('100 de ouro'),

  /// A última etapa abre o próximo andar.
  floor('Próximo andar');

  const StagePrize(this.label);

  final String label;
}

/// Um degrau da torre ranqueada.
typedef Stage = ({int shields, StagePrize prize});

/// A torre contra outros Caçadores: escudos sobem etapas e andares. Itens e
/// atributos não contam. Os valores de equilíbrio ficam aqui.
class Ranked {
  const Ranked({
    this.shields = 0,
    int? best,
    this.duelsToday = 0,
    this.daysThisWeek = 0,
  }) : best = best ?? shields;

  static const floors = 10;
  static const stagesPerFloor = 5;
  static const shieldsPerStage = 40;
  static const shieldsPerFloor = shieldsPerStage * stagesPerFloor;
  static const top = shieldsPerFloor * floors;

  static const winShields = 30;
  static const lossShields = 20;

  /// Limites de saúde: além disso, os duelos são só treino.
  static const duelsPerDay = 5;
  static const daysPerWeek = 5;

  /// Todos os degraus, de baixo para cima.
  static final List<Stage> stages = [
    for (var i = 0; i < floors * stagesPerFloor; i++)
      (
        shields: (i + 1) * shieldsPerStage,
        prize: StagePrize.values[i % stagesPerFloor],
      ),
  ];

  final int shields;

  /// Maior marca já alcançada: prêmio recebido não volta atrás.
  final int best;
  final int duelsToday;

  /// Dias da semana em que já houve duelo valendo, contando hoje.
  final int daysThisWeek;

  int get floor => min(floors, shields ~/ shieldsPerFloor + 1);

  int get _base => (floor - 1) * shieldsPerFloor;

  /// Etapa atual dentro do andar, a partir de 1.
  int get stage =>
      min(stagesPerFloor, (shields - _base) ~/ shieldsPerStage + 1);

  /// Quanto do andar já foi subido, de 0 a 1.
  double get climbed => (shields - _base) / shieldsPerFloor;

  /// O próximo degrau ainda não alcançado; nulo no topo.
  Stage? get next => stages.where((s) => s.shields > best).firstOrNull;

  bool received(Stage stage) => best >= stage.shields;

  int get duelsLeft => duelsToday == 0 && daysThisWeek >= daysPerWeek
      ? 0
      : max(0, duelsPerDay - duelsToday);

  /// Depois de um duelo valendo. Quem perde nunca cai de andar.
  Ranked after(DuelOutcome outcome) {
    if (duelsLeft == 0) return this;
    final now = switch (outcome) {
      DuelOutcome.win => min(top, shields + winShields),
      DuelOutcome.loss => max(_base, shields - lossShields),
      DuelOutcome.draw => shields,
    };
    return Ranked(
      shields: now,
      best: max(best, now),
      duelsToday: duelsToday + 1,
      daysThisWeek: duelsToday == 0 ? daysThisWeek + 1 : daysThisWeek,
    );
  }
}
