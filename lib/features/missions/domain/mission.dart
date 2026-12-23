import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../hunter/domain/hunter.dart';
import '../../progress/domain/progress.dart';
import 'day_log.dart';
import 'habit.dart';
import 'week.dart';

/// Algo a cumprir, com meta e prêmio, pronto para mostrar.
class Mission {
  const Mission({
    required this.icon,
    required this.title,
    required this.done,
    required this.goal,
    required this.xp,
    this.color = AppColors.ice,
  });

  factory Mission.workout(Progress progress, Hunter hunter, DateTime now) {
    final goal = progress.workoutGoal(hunter, now);
    final done = progress.day(now).workoutDone;
    return Mission(
      icon: Icons.fitness_center,
      title: 'Treinar $goal repetições',
      // Cumprida continua cumprida, mesmo se a meta mudar.
      done: done ? goal : progress.repsOn(now).clamp(0, goal - 1),
      goal: goal,
      xp: DayLog.workoutXp,
      color: AppColors.fire,
    );
  }

  factory Mission.habit(Habit habit, DayLog day) => Mission(
    icon: habit.icon,
    title: habit.label,
    done: day.count(habit),
    goal: habit.goal,
    xp: habit.xp,
  );

  /// As que contam para o baú do dia.
  static List<Mission> daily(Progress progress, Hunter hunter, DateTime now) {
    final day = progress.day(now);
    return [
      if (day.resting && !day.workoutDone)
        Mission.habit(Habit.stretch, day)
      else
        Mission.workout(progress, hunter, now),
      for (final habit in Habit.routine) Mission.habit(habit, day),
    ];
  }

  static List<Mission> weekly(Week week) => [
    Mission(
      icon: Icons.stairs_outlined,
      title: 'Vencer ${Week.floorsGoal} andares',
      done: week.floors.clamp(0, Week.floorsGoal),
      goal: Week.floorsGoal,
      xp: Week.missionXp,
      color: AppColors.fire,
    ),
    Mission(
      icon: Icons.bedtime_outlined,
      title: '${Week.nightsGoal} noites no horário',
      done: week.nights.clamp(0, Week.nightsGoal),
      goal: Week.nightsGoal,
      xp: Week.missionXp,
    ),
  ];

  final IconData icon;
  final String title;
  final int done;
  final int goal;
  final int xp;
  final Color color;

  bool get complete => done >= goal;
}
