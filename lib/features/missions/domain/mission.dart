import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Algo a cumprir, com meta e prêmio.
class Mission {
  const Mission({
    required this.icon,
    required this.title,
    required this.done,
    required this.goal,
    required this.xp,
    this.unit,
    this.note,
    this.color = AppColors.ice,
    this.countable = false,
  });

  final IconData icon;
  final String title;
  final int done;
  final int goal;
  final int xp;
  final String? unit;

  /// Substitui a contagem quando ela não diz nada, como no sono.
  final String? note;
  final Color color;

  /// Cresce aos poucos, um toque por vez.
  final bool countable;

  bool get complete => done >= goal;

  /// "5 de 8 copos".
  String get progress => ['$done de $goal', ?unit].join(' ');
}
