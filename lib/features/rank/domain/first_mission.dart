import 'package:flutter/material.dart';

import '../../missions/domain/habit.dart';
import '../../progress/domain/progress.dart';

/// Missões iniciais, uma de cada área do app. Cumpridas todas, em qualquer
/// dia e ordem, o Sistema revela o rank.
enum FirstMission {
  workout('Fazer o primeiro treino', Icons.fitness_center),
  water('Bater a meta de água', Icons.water_drop_outlined),
  meal('Registrar uma refeição', Icons.restaurant),
  sleep('Dormir no horário uma vez', Icons.bedtime_outlined),
  task('Criar e cumprir uma tarefa sua', Icons.star_outline),
  floor('Vencer o Andar 1 de um portal', Icons.stairs_outlined);

  const FirstMission(this.label, this.icon);

  final String label;
  final IconData icon;

  bool isDone(Progress progress) {
    final days = progress.days.values;
    return switch (this) {
      workout => progress.workouts.isNotEmpty,
      water => days.any((d) => d.isDone(Habit.water)),
      meal => days.any((d) => d.meals.isNotEmpty),
      sleep => days.any((d) => d.isDone(Habit.sleep)),
      task => days.any((d) => d.tasks.isNotEmpty),
      floor => progress.workouts.any((w) => w.cleared),
    };
  }

  static int countDone(Progress progress) =>
      values.where((m) => m.isDone(progress)).length;
}
