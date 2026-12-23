import 'package:flutter/material.dart';

import '../../../pose/domain/exercise.dart';
import '../../domain/dungeon_run.dart';

/// Aviso grande de que o chefe agora pede outro exercício, com o tempo que
/// resta para trocar de posição. É lido de longe.
class ExerciseSwitch extends StatelessWidget {
  const ExerciseSwitch({super.key, required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5A36);
    final theme = Theme.of(context);
    return ColoredBox(
      color: const Color(0xF2121212),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    'MUDE PARA',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontSize: 22,
                      letterSpacing: 4,
                    ),
                  ),
                  Text(
                    exercise.singular.toUpperCase(),
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 64,
                      height: 1.3,
                      shadows: const [Shadow(color: accent, blurRadius: 28)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    exercise.positionHint,
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 40),
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: DungeonRun.switchTime.inMilliseconds / 1000,
                      end: 0,
                    ),
                    duration: DungeonRun.switchTime,
                    builder: (_, left, _) => Text(
                      '${left.ceil()}',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 110,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
