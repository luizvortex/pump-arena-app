import 'package:flutter/material.dart';

/// Hábitos da rotina, informados pela própria pessoa.
enum Habit {
  water('Beber água', Icons.water_drop_outlined, goal: 8, unit: 'copos'),

  /// Cumprido quando as refeições somam a meta de proteína.
  protein('Comer proteína', Icons.restaurant, xp: 20),
  sleep('Dormir no horário', Icons.bedtime_outlined, xp: 20),

  /// Ocupa o lugar do treino no dia de descanso.
  stretch('Alongar 5 minutos', Icons.self_improvement, xp: 20);

  const Habit(this.label, this.icon, {this.goal = 1, this.unit, this.xp = 10});

  static const routine = [water, protein, sleep];

  final String label;
  final IconData icon;
  final int goal;
  final String? unit;
  final int xp;
}
