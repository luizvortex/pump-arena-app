import 'dart:math';

import '../../hunter/domain/hunter_class.dart';
import '../../pose/domain/exercise.dart';
import 'attribute.dart';
import 'workout.dart';

/// Nível e quanto falta para o próximo.
typedef Level = ({int number, int xp, int needed});

/// Tudo o que o Caçador evoluiu, calculado a partir dos treinos guardados.
/// Os valores de equilíbrio ficam todos aqui.
class Progress {
  const Progress({this.workouts = const [], this.spent = const {}});

  static const xpPerRep = 2;
  static const xpPerFloor = 30;

  /// Limites de saúde: além disso, treinar no mesmo dia não rende mais.
  static const dailyReps = 100;
  static const dailyFloors = 3;

  static const repsPerAttribute = 20;
  static const pointsPerLevel = 3;

  /// Do mais antigo ao mais novo.
  final List<Workout> workouts;

  /// Pontos já distribuídos.
  final Map<Attribute, int> spent;

  int get xp => workouts.fold(0, (sum, w) => sum + w.xp);
  Level get level => levelAt(xp);

  /// XP para passar do nível [n] ao próximo.
  static int xpFrom(int n) => (40 * pow(n, 1.3) / 10).round() * 10;

  static Level levelAt(int xp) {
    var number = 1;
    var left = xp;
    while (left >= xpFrom(number)) {
      left -= xpFrom(number);
      number++;
    }
    return (number: number, xp: left, needed: xpFrom(number));
  }

  /// Pontos esperando para serem distribuídos.
  int get points => max(
    0,
    (level.number - 1) * pointsPerLevel -
        spent.values.fold(0, (sum, n) => sum + n),
  );

  /// Quanto o atributo cresceu só com repetições.
  int trained(Attribute attribute) {
    final exercise = attribute.exercise;
    if (exercise == null) return 0;
    final reps = workouts.fold(
      0,
      (sum, w) => sum + (w.credited[exercise] ?? 0),
    );
    return reps ~/ repsPerAttribute;
  }

  /// O que foi conquistado: repetições e pontos, sem o valor da classe.
  int earned(Attribute attribute) =>
      trained(attribute) + (spent[attribute] ?? 0);

  int valueOf(Attribute attribute, HunterClass hunterClass) =>
      attribute.base(hunterClass) + earned(attribute);

  int get totalReps => workouts.fold(0, (sum, w) => sum + w.total);

  /// Mais repetições em um só treino.
  int get record => workouts.fold(0, (best, w) => max(best, w.total));

  /// Dias treinados na semana de [now]; 0 é segunda.
  Set<int> trainedThisWeek(DateTime now) {
    final today = Workout.dayOf(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return {
      for (final w in workouts)
        if (w.day.difference(monday).inDays case final d when d >= 0 && d < 7)
          d,
    };
  }

  /// Dias treinados sem quebrar o ritmo. Quem escolheu treinar 3 dias por
  /// semana tem 4 de descanso, e eles não quebram a sequência.
  int streak(DateTime now, {required int daysPerWeek}) {
    final maxGap = 8 - daysPerWeek;
    final days = {for (final w in workouts) w.day}.toList()
      ..sort((a, b) => b.compareTo(a));
    var next = Workout.dayOf(now);
    var count = 0;
    for (final day in days) {
      if (next.difference(day).inDays > maxGap) break;
      count++;
      next = day;
    }
    return count;
  }

  /// Junta [workout], calculando o que ele rende. Se já estava guardado, é
  /// substituído.
  Progress add(Workout workout) {
    final others = [
      for (final w in workouts)
        if (!w.isSame(workout)) w,
    ];
    final sameDay = others.where((w) => w.day == workout.day);
    var left = max<int>(
      0,
      dailyReps - sameDay.fold<int>(0, (sum, w) => sum + w.totalCredited),
    );
    final credited = <Exercise, int>{};
    for (final MapEntry(:key, :value) in workout.reps.entries) {
      final n = min(value, left);
      if (n > 0) credited[key] = n;
      left -= n;
    }
    final floorCounts =
        workout.cleared && sameDay.where((w) => w.cleared).length < dailyFloors;
    final result = Workout(
      startedAt: workout.startedAt,
      reps: workout.reps,
      cleared: workout.cleared,
      credited: credited,
      xp:
          credited.values.fold(0, (sum, n) => sum + n) * xpPerRep +
          (floorCounts ? xpPerFloor : 0),
    );
    return Progress(
      workouts: [...others, result]
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt)),
      spent: spent,
    );
  }

  /// Distribui pontos. Não faz nada se eles não bastam.
  Progress spend(Map<Attribute, int> choice) {
    final total = choice.values.fold(0, (sum, n) => sum + n);
    if (total > points || choice.values.any((n) => n < 0)) return this;
    return Progress(
      workouts: workouts,
      spent: {
        for (final a in Attribute.values)
          if ((spent[a] ?? 0) + (choice[a] ?? 0) case final n when n > 0) a: n,
      },
    );
  }
}

/// O que um treino mudou.
class Gain {
  const Gain({
    required this.before,
    required this.after,
    required this.workout,
  });

  final Progress before;
  final Progress after;

  /// Já com o XP calculado.
  final Workout workout;

  int get levels => after.level.number - before.level.number;
  int get points => levels * Progress.pointsPerLevel;

  /// Uma parte do treino passou do limite do dia.
  bool get overLimit => workout.totalCredited < workout.total;

  Map<Attribute, int> get attributes => {
    for (final a in Attribute.values)
      if (after.trained(a) - before.trained(a) case final n when n > 0) a: n,
  };
}
