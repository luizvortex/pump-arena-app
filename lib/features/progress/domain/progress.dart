import 'dart:math';

import '../../food/domain/protein_goal.dart';
import '../../hunter/domain/hunter.dart';
import '../../hunter/domain/hunter_class.dart';
import '../../missions/domain/day_log.dart';
import '../../missions/domain/habit.dart';
import '../../missions/domain/routine.dart';
import '../../missions/domain/week.dart';
import '../../pose/domain/exercise.dart';
import '../../rank/domain/first_mission.dart';
import '../../rank/domain/rank.dart';
import 'attribute.dart';
import 'workout.dart';

/// Nível e quanto falta para o próximo.
typedef Level = ({int number, int xp, int needed});

/// Tudo o que o Caçador evoluiu, calculado a partir dos treinos e dos
/// dias guardados.
/// Os valores de equilíbrio ficam todos aqui.
class Progress {
  const Progress({
    this.workouts = const [],
    this.spent = const {},
    this.days = const {},
    this.routine = const Routine(),
    this.seenRank,
    this.towerGold = 0,
    this.clanGold = 0,
  });

  static const xpPerRep = 2;
  static const xpPerFloor = 30;

  /// Limites de saúde: além disso, treinar no mesmo dia não rende mais.
  static const dailyReps = 100;
  static const dailyFloors = 3;

  static const repsPerAttribute = 20;
  static const habitsPerAttribute = 10;
  static const goldPerFloor = 10;

  /// O portal do dia rende uma vez, fora do limite de andares.
  static const xpPerPortal = 60;
  static const goldPerPortal = 25;

  /// A meta de treino sobe 10% a cada semana cumprida, até aqui.
  static const maxWorkoutGoal = 40;
  static const pointsPerLevel = 3;

  /// Até onde a rotina leva quem não treina. Daí em diante, cada XP de
  /// treino libera [routinePerTraining] da rotina; o resto fica guardado.
  static const routineLevel = 10;
  static const routinePerTraining = 2;
  static final int _freeRoutineXp = [
    for (var n = 1; n < routineLevel; n++) xpFrom(n),
  ].fold<int>(0, (sum, xp) => sum + xp);

  /// Do mais antigo ao mais novo.
  final List<Workout> workouts;

  /// Pontos já distribuídos.
  final Map<Attribute, int> spent;

  /// Missões de cada dia, por data sem hora.
  final Map<DateTime, DayLog> days;
  final Routine routine;

  /// O maior rank que já foi mostrado; nulo antes da revelação.
  final Rank? seenRank;

  /// Ouro das etapas da torre ranqueada, como o servidor informou.
  final int towerGold;

  /// Ouro que os clãs já deram, como o servidor informou.
  final int clanGold;

  Progress _with({
    List<Workout>? workouts,
    Map<Attribute, int>? spent,
    Map<DateTime, DayLog>? days,
    Routine? routine,
  }) => Progress(
    workouts: workouts ?? this.workouts,
    spent: spent ?? this.spent,
    days: days ?? this.days,
    routine: routine ?? this.routine,
    seenRank: seenRank,
    towerGold: towerGold,
    clanGold: clanGold,
  );

  int get xp => _trainingXp + min(_routineXp, _routineLimit);

  /// XP da rotina à espera de treino.
  int get heldXp => max(0, _routineXp - _routineLimit);

  /// Conferido pela câmera.
  int get _trainingXp =>
      workouts.fold<int>(0, (sum, w) => sum + w.xp) +
      days.values.fold<int>(0, (sum, d) => sum + d.trainingXp) +
      _weeks.fold<int>(0, (sum, w) => sum + w.trainingXp);

  /// Marcado pela pessoa.
  int get _routineXp =>
      days.values.fold<int>(0, (sum, d) => sum + d.routineXp) +
      _weeks.fold<int>(0, (sum, w) => sum + w.routineXp);

  int get _routineLimit => _freeRoutineXp + routinePerTraining * _trainingXp;

  int get gold =>
      towerGold +
      clanGold +
      workouts
          .where((w) => w.floorCredited)
          .fold<int>(
            0,
            (sum, w) => sum + (w.portal == null ? goldPerFloor : goldPerPortal),
          ) +
      days.values.fold<int>(0, (sum, d) => sum + d.gold) +
      _weeks.fold<int>(0, (sum, w) => sum + w.gold);

  DayLog day(DateTime at) => days[Workout.dayOf(at)] ?? const DayLog();
  Progress withDay(DateTime at, DayLog log) =>
      _with(days: {...days, Workout.dayOf(at): log});

  Progress withRoutine(Routine routine) => _with(routine: routine);

  Week week(DateTime at) => _weekFrom(Week.startOf(Workout.dayOf(at)));

  Week _weekFrom(DateTime monday) {
    bool inside(DateTime day) => Week.startOf(day) == monday;
    return Week(
      floors: workouts.where((w) => w.cleared && inside(w.day)).length,
      nights: days.entries
          .where((e) => inside(e.key) && e.value.isDone(Habit.sleep))
          .length,
    );
  }

  Iterable<Week> get _weeks => {
    for (final w in workouts) Week.startOf(w.day),
    for (final day in days.keys) Week.startOf(day),
  }.map(_weekFrom);

  int repsOn(DateTime at) {
    final day = Workout.dayOf(at);
    return workouts
        .where((w) => w.day == day)
        .fold<int>(0, (sum, w) => sum + w.total);
  }

  /// Todas as repetições do dia, por exercício.
  Map<Exercise, int> countsOn(DateTime at) {
    final day = Workout.dayOf(at);
    final counts = <Exercise, int>{};
    for (final w in workouts.where((w) => w.day == day)) {
      for (final MapEntry(:key, :value) in w.reps.entries) {
        counts[key] = (counts[key] ?? 0) + value;
      }
    }
    return counts;
  }

  /// Repetições da missão do dia. Parte da experiência e sobe só com as
  /// semanas passadas em que a pessoa treinou os dias que prometeu.
  int workoutGoal(Hunter hunter, DateTime now) {
    final base = switch (hunter.experience) {
      Experience.beginner => 10,
      Experience.returning => 15,
      Experience.regular => 20,
    };
    final current = Week.startOf(Workout.dayOf(now));
    final trained = <DateTime, int>{};
    for (final day in {for (final w in workouts) w.day}) {
      final monday = Week.startOf(day);
      if (monday.isBefore(current)) {
        trained[monday] = (trained[monday] ?? 0) + 1;
      }
    }
    final kept = trained.values.where((n) => n >= hunter.daysPerWeek).length;
    return min(maxWorkoutGoal, (base * pow(1.1, kept)).round());
  }

  int proteinGoal(Hunter hunter) =>
      routine.protein ?? ProteinGoal.suggested(hunter);

  /// Descansos que ainda dá para marcar nesta semana, contando hoje.
  int restsLeft(Hunter hunter, DateTime now) {
    final today = Workout.dayOf(now);
    final used = days.entries.where(
      (e) =>
          e.key != today &&
          Week.startOf(e.key) == Week.startOf(today) &&
          e.value.resting &&
          !e.value.workoutDone,
    );
    return max(0, 7 - hunter.daysPerWeek - used.length);
  }

  /// Cumpre a missão de treino do dia se a meta foi atingida.
  Progress checkWorkout(Hunter? hunter, DateTime at) =>
      hunter == null ||
          day(at).workoutDone ||
          repsOn(at) < workoutGoal(hunter, at)
      ? this
      : withDay(at, day(at).copyWith(workoutDone: true));

  /// Cumpre o que a meta atual já dá por feito; o que foi cumprido fica. É o
  /// mesmo objeto se nada mudou.
  Progress checkDay(Hunter? hunter, DateTime at) {
    if (hunter == null) return this;
    final log = day(at);
    final eaten =
        !log.isDone(Habit.protein) && log.protein >= proteinGoal(hunter);
    return (eaten ? withDay(at, log.change(Habit.protein, 1)) : this)
        .checkWorkout(hunter, at);
  }

  /// Como estava antes de [workout].
  Progress without(Workout workout, Hunter? hunter) {
    final others = [
      for (final w in workouts)
        if (!w.isSame(workout)) w,
    ];
    if (others.length == workouts.length) return this;
    final at = workout.day;
    return _with(workouts: others)
        .withDay(at, day(at).copyWith(workoutDone: false))
        .checkWorkout(hunter, at);
  }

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

  /// Nulo até as missões iniciais serem cumpridas. Depois de revelado não
  /// volta a se esconder, mesmo se algo for desmarcado.
  Rank? get rank =>
      seenRank != null ||
          FirstMission.countDone(this) == FirstMission.values.length
      ? Rank.at(level.number)
      : null;

  /// O rank que falta mostrar: na revelação ou quando sobe.
  Rank? get newRank => switch ((rank, seenRank)) {
    (final now?, final seen) when seen == null || now.index > seen.index => now,
    _ => null,
  };

  /// Pontos esperando para serem distribuídos.
  int get points => max(
    0,
    (level.number - 1) * pointsPerLevel -
        spent.values.fold<int>(0, (sum, n) => sum + n),
  );

  /// Quanto o atributo cresceu com treino e rotina, sem os pontos.
  int trained(Attribute attribute) {
    final exercise = attribute.exercise;
    if (exercise == null) {
      final done = days.values.fold<int>(
        0,
        (sum, d) =>
            sum +
            (attribute == Attribute.vitality
                ? d.habits.keys.where(d.isDone).length
                : d.tasksDone + (d.chestOpen ? 1 : 0)),
      );
      return done ~/ habitsPerAttribute;
    }
    final reps = workouts.fold<int>(
      0,
      (sum, w) => sum + (w.credited[exercise] ?? 0),
    );
    return reps ~/ repsPerAttribute;
  }

  /// O que foi conquistado: treino, rotina e pontos, sem o valor da classe.
  int earned(Attribute attribute) =>
      trained(attribute) + (spent[attribute] ?? 0);

  int valueOf(Attribute attribute, HunterClass hunterClass) =>
      attribute.base(hunterClass) + earned(attribute);

  int get totalReps => workouts.fold<int>(0, (sum, w) => sum + w.total);

  /// Mais repetições em um só treino.
  int get record => workouts.fold<int>(0, (best, w) => max(best, w.total));

  /// Dias treinados na semana de [now]; 0 é segunda.
  Set<int> trainedThisWeek(DateTime now) {
    final monday = Week.startOf(Workout.dayOf(now));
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
        workout.cleared &&
        (workout.portal == null
            ? sameDay.where((w) => w.cleared && w.portal == null).length <
                  dailyFloors
            : !others.any((w) => w.cleared && w.portal == workout.portal));
    final result = Workout(
      startedAt: workout.startedAt,
      day: workout.day,
      reps: workout.reps,
      cleared: workout.cleared,
      portal: workout.portal,
      floorCredited: floorCounts,
      credited: credited,
      xp:
          credited.values.fold<int>(0, (sum, n) => sum + n) * xpPerRep +
          (!floorCounts
              ? 0
              : workout.portal == null
              ? xpPerFloor
              : xpPerPortal),
    );
    return _with(
      workouts: [...others, result]
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt)),
    );
  }

  /// Distribui pontos. Não faz nada se eles não bastam.
  Progress spend(Map<Attribute, int> choice) {
    final total = choice.values.fold<int>(0, (sum, n) => sum + n);
    if (total > points || choice.values.any((n) => n < 0)) return this;
    return _with(
      spent: {
        for (final a in Attribute.values)
          if ((spent[a] ?? 0) + (choice[a] ?? 0) case final n when n > 0) a: n,
      },
    );
  }
}
