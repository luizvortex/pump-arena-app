import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:pump_arena/features/rank/domain/first_mission.dart';
import 'package:pump_arena/features/rank/domain/rank.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final day1 = DateTime(2027, 1, 4, 9);
DateTime day(int n) => day1.add(Duration(days: n));

void main() {
  test('todos começam no E e o nível faz subir', () {
    expect(Rank.at(1), Rank.e);
    expect(Rank.at(9), Rank.e);
    expect(Rank.at(10), Rank.d);
    expect(Rank.at(20), Rank.c);
    expect(Rank.at(35), Rank.b);
    expect(Rank.at(50), Rank.a);
    expect(Rank.at(69), Rank.a);
    expect(Rank.at(500), Rank.s);
    expect(Rank.s.next, isNull);
  });

  test('cada missão inicial conta sozinha, em qualquer dia', () {
    var progress = const Progress();
    void check(FirstMission mission, int done) {
      expect(mission.isDone(progress), isTrue, reason: mission.label);
      expect(FirstMission.countDone(progress), done);
      expect(progress.rank, done == 6 ? Rank.e : isNull);
    }

    progress = progress.add(
      Workout(startedAt: day(0), reps: const {Exercise.pushUp: 5}),
    );
    check(FirstMission.workout, 1);
    // Um copo não basta: é a meta do dia.
    progress = progress.withDay(day(1), const DayLog().change(Habit.water, 7));
    expect(FirstMission.water.isDone(progress), isFalse);
    progress = progress.withDay(day(1), const DayLog().change(Habit.water, 8));
    check(FirstMission.water, 2);
    // Já uma refeição basta, sem bater a proteína.
    progress = progress.withDay(
      day(2),
      const DayLog().addMeal(Meal(at: day(2), label: 'Ovo', protein: 6), 100),
    );
    check(FirstMission.meal, 3);
    progress = progress.withDay(day(3), const DayLog().change(Habit.sleep, 1));
    check(FirstMission.sleep, 4);
    progress = progress.withDay(day(4), const DayLog().toggleTask('Ler'));
    check(FirstMission.task, 5);
    progress = progress.add(
      Workout(
        startedAt: day(5),
        reps: const {Exercise.pushUp: 10},
        cleared: true,
      ),
    );
    check(FirstMission.floor, 6);
    expect(progress.newRank, Rank.e);
  });

  test('nível alto não revela o rank sem as missões iniciais', () {
    var progress = const Progress();
    for (var i = 0; i < 60; i++) {
      progress = progress.add(
        Workout(startedAt: day(i), reps: const {Exercise.pushUp: 100}),
      );
    }
    expect(progress.level.number, greaterThan(10));
    expect(progress.rank, isNull);
    expect(progress.newRank, isNull);
  });

  test(
    'revelado, não se esconde nem é mostrado de novo; só ao subir',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final store = ProgressStore();
      await store.sawRank(Rank.e);
      var progress = await store.load();
      expect(progress.rank, Rank.e);
      expect(progress.newRank, isNull);
      for (var i = 0; progress.level.number < 10; i++) {
        expect(progress.newRank, isNull);
        progress = progress.add(
          Workout(startedAt: day(i), reps: const {Exercise.pushUp: 100}),
        );
      }
      expect(progress.newRank, Rank.d);
    },
  );
}
