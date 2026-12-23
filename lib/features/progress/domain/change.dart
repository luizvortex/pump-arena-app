import '../../missions/domain/habit.dart';
import 'attribute.dart';
import 'progress.dart';
import 'workout.dart';

enum Milestone {
  workout('Missão de treino cumprida'),
  protein('Meta de proteína atingida'),
  dayChest('Baú do dia aberto'),
  weekFloors('Andares da semana vencidos'),
  weekNights('Noites da semana cumpridas'),
  weekChest('Baú da semana aberto');

  const Milestone(this.label);

  final String label;
}

/// O que mudou entre um momento e outro.
class Change {
  const Change({required this.before, required this.after, required this.at});

  final Progress before;
  final Progress after;
  final DateTime at;

  int get xp => after.xp - before.xp;

  /// XP que foi para o guardado; negativo se um treino liberou.
  int get held => after.heldXp - before.heldXp;
  int get gold => after.gold - before.gold;
  int get levels => after.level.number - before.level.number;
  int get points => levels * Progress.pointsPerLevel;

  Map<Attribute, int> get attributes => {
    for (final a in Attribute.values)
      if (after.trained(a) - before.trained(a) case final n when n > 0) a: n,
  };

  Set<Milestone> get milestones => _reached(after).difference(_reached(before));

  Set<Milestone> _reached(Progress progress) {
    final day = progress.day(at);
    final week = progress.week(at);
    return {
      if (day.workoutDone) Milestone.workout,
      if (day.isDone(Habit.protein)) Milestone.protein,
      if (day.chestOpen) Milestone.dayChest,
      if (week.floorsDone) Milestone.weekFloors,
      if (week.nightsDone) Milestone.weekNights,
      if (week.chestOpen) Milestone.weekChest,
    };
  }
}

/// O que um treino mudou.
class Gain extends Change {
  Gain({required super.before, required super.after, required this.workout})
    : super(at: workout.startedAt);

  /// Já com o XP calculado.
  final Workout workout;

  /// Uma parte do treino passou do limite do dia.
  bool get overLimit => workout.totalCredited < workout.total;
}
