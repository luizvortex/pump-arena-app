import '../../hunter/domain/hunter.dart';
import '../../missions/domain/day_log.dart';
import '../../missions/domain/habit.dart';
import '../../missions/domain/week.dart';
import '../../progress/domain/progress.dart';
import '../../progress/domain/workout.dart';

typedef PlannedReminder = ({DateTime at, String title, String body});

/// Quantos dias ficam agendados. O plano é refeito a cada uso do app; quem
/// para de abrir deixa de ser avisado depois disso.
const reminderDays = 7;

/// Horas dos avisos de água, em minutos desde a meia-noite. A tela de
/// lembretes escreve as mesmas horas.
const waterTimes = [10 * 60, 14 * 60, 17 * 60];

/// Quanto antes da hora de dormir vem o aviso.
const sleepAhead = 30;

/// Os próximos avisos, sem o que já foi cumprido hoje.
List<PlannedReminder> planReminders(
  Hunter hunter,
  Progress progress,
  DateTime now,
) {
  final routine = progress.routine;
  final reminders = routine.reminders;
  final thisWeek = Week.startOf(Workout.dayOf(now));
  final trained = progress.trainedThisWeek(now).length;
  final plan = <PlannedReminder>[];

  for (var i = 0; i < reminderDays; i++) {
    final day = DateTime(now.year, now.month, now.day + i);
    final log = i == 0 ? progress.day(now) : const DayLog();
    void add(int minutes, String title, String body) {
      final at = DateTime(day.year, day.month, day.day, 0, minutes);
      if (at.isAfter(now)) plan.add((at: at, title: title, body: body));
    }

    // Quem já treinou os dias prometidos na semana pode descansar em paz.
    final kept =
        Week.startOf(Workout.dayOf(day)) == thisWeek &&
        trained >= hunter.daysPerWeek;
    if (reminders.workout && !log.workoutDone && !log.resting && !kept) {
      add(
        reminders.workoutAt,
        'Hora do treino',
        'O portal está aberto, ${hunter.name}.',
      );
    }
    if (reminders.water && !log.isDone(Habit.water)) {
      for (final minutes in waterTimes) {
        add(minutes, 'Um copo de água', 'Marque no app e some para o baú.');
      }
    }
    if (reminders.sleep) {
      add(
        (routine.bedtime - sleepAhead) % (24 * 60),
        'Hora de desacelerar',
        'Dormir até ${routine.bedtimeLabel} vale '
            '+${Habit.sleep.xp} XP.',
      );
    }
  }
  return plan..sort((a, b) => a.at.compareTo(b.at));
}
