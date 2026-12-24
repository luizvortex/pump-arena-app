import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/missions/domain/routine.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminders.dart';

void main() {
  const hunter = Hunter(name: 'Ana', daysPerWeek: 2);
  // Uma quarta-feira.
  final now = DateTime(2026, 12, 23, 12);

  Progress with_(
    Reminders reminders, {
    DayLog day = const DayLog(),
    int bedtime = Routine.defaultBedtime,
    List<DateTime> workouts = const [],
  }) => Progress(
    routine: Routine(reminders: reminders, bedtime: bedtime),
    workouts: [
      for (final at in workouts) Workout(startedAt: at, reps: const {}),
    ],
  ).withDay(now, day);

  List<DateTime> times(Progress progress) => [
    for (final reminder in planReminders(hunter, progress, now)) reminder.at,
  ];

  test('nada é agendado sem a pessoa ligar', () {
    expect(times(with_(const Reminders())), isEmpty);
    expect(const Routine().reminders.toJson(), {
      'workout': false,
      'workoutAt': 18 * 60,
      'water': false,
      'sleep': false,
    });
  });

  test('o treino avisa por uma semana, na hora escolhida', () {
    final plan = times(
      with_(const Reminders(workout: true, workoutAt: 19 * 60 + 5)),
    );
    expect(plan, hasLength(reminderDays));
    expect(plan.first, DateTime(2026, 12, 23, 19, 5));
    expect(plan.last, DateTime(2026, 12, 29, 19, 5));
  });

  test('hora que já passou hoje fica para amanhã', () {
    final plan = times(with_(const Reminders(workout: true, workoutAt: 60)));
    expect(plan.first, DateTime(2026, 12, 24, 1));
  });

  test('treino feito ou descanso marcado cala o aviso só de hoje', () {
    for (final day in [
      const DayLog().copyWith(workoutDone: true),
      const DayLog().rest(true),
    ]) {
      final plan = times(with_(const Reminders(workout: true), day: day));
      expect(plan.first, DateTime(2026, 12, 24, 18));
      expect(plan, hasLength(reminderDays - 1));
    }
  });

  test('com os dias da semana cumpridos, só volta na segunda', () {
    final plan = times(
      with_(
        const Reminders(workout: true),
        workouts: [DateTime(2026, 12, 21, 8), DateTime(2026, 12, 22, 8)],
      ),
    );
    expect(plan.first, DateTime(2026, 12, 28, 18));
  });

  test('a água para depois de cumprida', () {
    var day = const DayLog();
    expect(times(with_(const Reminders(water: true), day: day)).take(3), [
      DateTime(2026, 12, 23, 14),
      DateTime(2026, 12, 23, 17),
      DateTime(2026, 12, 24, 10),
    ]);
    for (var i = 0; i < Habit.water.goal; i++) {
      day = day.change(Habit.water, 1);
    }
    expect(
      times(with_(const Reminders(water: true), day: day)).first,
      DateTime(2026, 12, 24, 10),
    );
  });

  test('dormir avisa meia hora antes, mesmo depois da meia-noite', () {
    expect(
      times(with_(const Reminders(sleep: true))).first,
      DateTime(2026, 12, 23, 22),
    );
    expect(
      times(with_(const Reminders(sleep: true), bedtime: 15)).first,
      DateTime(2026, 12, 23, 23, 45),
    );
  });

  test('os três ligados cabem no limite de 64 avisos do iPhone', () {
    final plan = planReminders(
      hunter,
      with_(const Reminders(workout: true, water: true, sleep: true)),
      DateTime(2026, 12, 23),
    );
    expect(plan.length, lessThanOrEqualTo(64));
  });

  test('a escolha é salva com a rotina', () {
    final routine = const Routine().withReminders(
      const Reminders(workout: true, workoutAt: 425, sleep: true),
    );
    final loaded = Routine.fromJson(routine.toJson());
    expect(loaded.reminders.toJson(), routine.reminders.toJson());
    expect(
      Routine.fromJson(const {'tasks': <String>[]}).reminders.workout,
      isFalse,
    );
  });
}
