/// Resumo de uma semana, de segunda a domingo.
class Week {
  const Week({this.floors = 0, this.nights = 0});

  static const floorsGoal = 3;
  static const nightsGoal = 5;
  static const missionXp = 150;
  static const chestGold = 100;

  final int floors;
  final int nights;

  bool get floorsDone => floors >= floorsGoal;
  bool get nightsDone => nights >= nightsGoal;

  int get chestCount => (floorsDone ? 1 : 0) + (nightsDone ? 1 : 0);
  static const chestGoal = 2;
  bool get chestOpen => chestCount == chestGoal;

  /// Os andares passam pela câmera; as noites são marcadas pela pessoa.
  int get trainingXp => floorsDone ? missionXp : 0;
  int get routineXp => nightsDone ? missionXp : 0;
  int get xp => trainingXp + routineXp;
  int get gold => chestOpen ? chestGold : 0;

  /// Segunda-feira da semana de [day], que já vem sem hora.
  static DateTime startOf(DateTime day) =>
      day.subtract(Duration(days: day.weekday - 1));
}
