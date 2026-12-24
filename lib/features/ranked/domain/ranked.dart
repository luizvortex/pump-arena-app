import 'dart:math';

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

  /// Baús ficam guardados até existirem itens de verdade.
  bool get kept => this == chest || this == bigChest;
}

/// Um degrau da torre ranqueada.
typedef Stage = ({int runes, StagePrize prize});

/// A torre contra outros Caçadores. As portas são seladas: vencer acende runas,
/// perder apaga algumas, e elas abrem etapas e andares. Itens e atributos não
/// contam.
///
/// Quem calcula é o servidor (supabase/migrations, ranqueada); os valores
/// daqui servem para mostrar e precisam ser os mesmos de lá.
class Ranked {
  const Ranked({
    this.runes = 0,
    int? best,
    this.duelsToday = 0,
    this.daysThisWeek = 0,
    this.duelsLeft = duelsPerDay,
    this.gold = 0,
  }) : best = best ?? runes;

  factory Ranked.fromJson(Map<String, Object?> json) => Ranked(
    runes: json['runes'] as int,
    best: json['best'] as int,
    duelsToday: json['today'] as int,
    daysThisWeek: json['days'] as int,
    duelsLeft: json['left'] as int,
    gold: json['gold'] as int,
  );

  static const floors = 10;
  static const stagesPerFloor = 5;
  static const runesPerStage = 40;
  static const runesPerFloor = runesPerStage * stagesPerFloor;
  static const top = runesPerFloor * floors;

  static const winRunes = 30;
  static const lossRunes = 20;

  /// Limites de saúde: além disso, os duelos são só treino.
  static const duelsPerDay = 5;
  static const daysPerWeek = 5;

  /// Todos os degraus, de baixo para cima.
  static final List<Stage> stages = [
    for (var i = 0; i < floors * stagesPerFloor; i++)
      (
        runes: (i + 1) * runesPerStage,
        prize: StagePrize.values[i % stagesPerFloor],
      ),
  ];

  final int runes;

  /// Maior marca já alcançada: prêmio recebido não volta atrás.
  final int best;
  final int duelsToday;

  /// Dias da semana em que já houve duelo valendo, contando hoje.
  final int daysThisWeek;

  /// Quantos ainda valem hoje.
  final int duelsLeft;

  /// Todo o ouro que as etapas já deram.
  final int gold;

  /// Acabou a semana, e não só o dia.
  bool get weekOver =>
      duelsLeft == 0 && duelsToday == 0 && daysThisWeek >= daysPerWeek;

  int get floor => min(floors, runes ~/ runesPerFloor + 1);

  int get _base => (floor - 1) * runesPerFloor;

  /// Etapa atual dentro do andar, a partir de 1.
  int get stage => min(stagesPerFloor, (runes - _base) ~/ runesPerStage + 1);

  /// Quanto do andar já foi subido, de 0 a 1.
  double get climbed => (runes - _base) / runesPerFloor;

  /// O próximo degrau ainda não alcançado; nulo no topo.
  Stage? get next => stages.where((s) => s.runes > best).firstOrNull;

  bool received(Stage stage) => best >= stage.runes;
}
