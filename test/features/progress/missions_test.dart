import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/missions/domain/routine.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/attribute.dart';
import 'package:pump_arena/features/progress/domain/change.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Uma quarta-feira.
final now = DateTime(2026, 12, 23, 18);
DateTime daysAgo(int n) => DateTime(2026, 12, 23 - n, 9);

const luiz = Hunter(name: 'Luiz');

Workout workout(int reps, DateTime at, {bool cleared = false}) =>
    Workout(startedAt: at, reps: {Exercise.pushUp: reps}, cleared: cleared);

DayLog routineDone(DayLog day) => day
    .change(Habit.water, 8)
    .addMeal(Meal(at: now, label: 'Frango', protein: 100), 100)
    .change(Habit.sleep, 1);

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('dia completo rende 110 XP e o baú', () {
    final day = routineDone(const DayLog(workoutDone: true));
    expect(day.chestOpen, isTrue);
    expect(day.xp, 110);
    expect(day.gold, 50);
  });

  test('o que é só marcado não vira ouro', () {
    final day = routineDone(const DayLog().rest(true).change(Habit.stretch, 1));
    expect(day.chestOpen, isTrue);
    expect(day.gold, 0);
    // Alongar só vale no descanso.
    expect(day.rest(false).chestOpen, isFalse);
    expect(day.rest(false).xp, day.xp - 40);
  });

  test('marcar além da meta não soma, e desmarcar desfaz', () {
    var day = const DayLog();
    for (var i = 0; i < 20; i++) {
      day = day.change(Habit.water, 1);
    }
    expect(day.count(Habit.water), 8);
    expect(day.xp, 10);
    expect(day.change(Habit.water, -1).xp, 0);
    expect(day.change(Habit.sleep, -1).count(Habit.sleep), 0);
    for (final task in ['a', 'b', 'c', 'd']) {
      day = day.toggleTask(task);
    }
    expect(day.xp, 10 + 3 * 10);
    expect(day.toggleTask('a').tasks, hasLength(3));
  });

  test('a meta de treino sobe só com semanas cumpridas', () {
    int goal(Progress p, [Hunter h = luiz]) => p.workoutGoal(h, now);
    expect(goal(const Progress()), 10);
    expect(
      goal(
        const Progress(),
        const Hunter(name: 'Ana', experience: Experience.regular),
      ),
      20,
    );
    var progress = const Progress();
    // Três dias na semana passada; dois na retrasada; três nesta.
    for (final n in [9, 8, 7, 15, 14, 2, 1, 0]) {
      progress = progress.add(workout(5, daysAgo(n)));
    }
    expect(goal(progress), 11);
    // Nunca passa do teto.
    for (var n = 10; n < 400; n++) {
      progress = progress.add(workout(5, daysAgo(n)));
    }
    expect(goal(progress), Progress.maxWorkoutGoal);
  });

  test('descansos da semana seguem os dias escolhidos', () {
    var progress = const Progress();
    expect(progress.restsLeft(luiz, now), 4);
    progress = progress
        .withDay(daysAgo(1), const DayLog(resting: true))
        .withDay(daysAgo(2), const DayLog(resting: true))
        .withDay(daysAgo(3), const DayLog(resting: true)); // outra semana
    expect(progress.restsLeft(luiz, now), 2);
  });

  test('semana: andares e noites, com baú', () {
    var progress = const Progress();
    for (var n = 0; n < 5; n++) {
      progress = progress.withDay(
        DateTime(2026, 12, 21 + n),
        const DayLog().change(Habit.sleep, 1),
      );
    }
    expect(progress.week(now).nightsDone, isTrue);
    expect(progress.xp, 5 * 20 + 150);
    for (var n = 0; n < 3; n++) {
      progress = progress.add(workout(1, daysAgo(n), cleared: true));
    }
    expect(progress.week(now).chestOpen, isTrue);
    expect(progress.gold, 3 * 10 + 100);
    expect(progress.xp, 5 * 20 + 150 + 3 * 32 + 150);
  });

  test('rotina aumenta vitalidade, e tarefas aumentam foco', () {
    var progress = const Progress();
    for (var n = 0; n < 5; n++) {
      progress = progress.withDay(
        daysAgo(n),
        routineDone(const DayLog(tasks: {'Ler', 'Estudar'})),
      );
    }
    expect(progress.trained(Attribute.vitality), 1);
    expect(progress.trained(Attribute.focus), 1);
  });

  group('limite de quem não treina', () {
    /// [days] dias de rotina completa, sem treino.
    Progress onlyRoutine(int days) {
      var progress = const Progress();
      for (var i = 0; i < days; i++) {
        progress = progress.withDay(daysAgo(i), routineDone(const DayLog()));
      }
      return progress;
    }

    test('para no começo do nível 10 e guarda o resto', () {
      expect(onlyRoutine(20).heldXp, 0);
      final year = onlyRoutine(364);
      expect(year.level.number, 10);
      expect(year.level.xp, 0);
      expect(year.heldXp, greaterThan(10000));
    });

    test('treinar libera aos poucos', () {
      final before = onlyRoutine(364);
      final after = before.add(workout(10, now));
      // 20 XP do treino e 40 do que estava guardado.
      expect(after.xp - before.xp, 60);
      expect(before.heldXp - after.heldXp, 40);
      expect(after.level.number, 10);
    });

    test('quem treina 3 vezes por semana nunca esbarra nele', () {
      const hunter = Hunter(name: 'Luiz');
      var progress = const Progress();
      for (var i = 363; i >= 0; i--) {
        final at = daysAgo(i);
        progress = progress.withDay(
          at,
          routineDone(
            const DayLog(),
          ).toggleTask('a').toggleTask('b').toggleTask('c'),
        );
        if (i % 7 < 3) {
          progress = progress
              .add(workout(15, at, cleared: true))
              .checkWorkout(hunter, at);
        }
        if (i % 30 == 0) expect(progress.heldXp, 0);
      }
    });
  });

  test('tarefas: até três, sem vazia nem repetida', () {
    var routine = const Routine().addTask(' Ler ').addTask('Ler').addTask(' ');
    expect(routine.tasks, ['Ler']);
    routine = routine.addTask('B').addTask('C').addTask('D');
    expect(routine.tasks, ['Ler', 'B', 'C']);
    expect(routine.removeTask('B').tasks, ['Ler', 'C']);
    expect(routine.bedtimeLabel, '22:30');
    expect(routine.withBedtime(65).bedtimeLabel, '01:05');
  });

  group('guardado no aparelho', () {
    test('treinos do dia somam até cumprir a missão, uma vez só', () async {
      await HunterStore().save(luiz);
      final store = ProgressStore();
      final first = await store.record(workout(6, daysAgo(0)));
      expect(first.milestones, isEmpty);
      final at = daysAgo(0).add(const Duration(hours: 1));
      final second = await store.record(workout(4, at));
      expect(second.milestones, {Milestone.workout});
      expect(second.xp, 4 * 2 + 40);
      // O mesmo treino guardado de novo mostra o ganho inteiro, sem dobrar.
      final again = await store.record(workout(5, at));
      expect(again.milestones, {Milestone.workout});
      expect(again.xp, 5 * 2 + 40);
      expect((await store.load()).xp, 11 * 2 + 40);
    });

    test('dias e rotina voltam iguais', () async {
      final store = ProgressStore();
      await store.log(now, (day) => routineDone(day).toggleTask('Ler'));
      await store.saveRoutine(
        const Routine().addTask('Ler').withBedtime(23 * 60),
      );
      final loaded = await ProgressStore().load();
      expect(
        loaded.day(now).toJson(),
        routineDone(const DayLog(tasks: {'Ler'})).toJson(),
      );
      expect(loaded.day(daysAgo(1)).xp, 0);
      expect(loaded.routine.tasks, ['Ler']);
      expect(loaded.routine.bedtimeLabel, '23:00');
    });

    test('o baú aparece quando a última missão é cumprida', () async {
      await HunterStore().save(luiz);
      final store = ProgressStore();
      await store.log(now, routineDone);
      final gain = await store.record(workout(12, daysAgo(0), cleared: true));
      expect(gain.milestones, {Milestone.workout, Milestone.dayChest});
      expect(gain.gold, 10 + 50);
    });
  });
}
