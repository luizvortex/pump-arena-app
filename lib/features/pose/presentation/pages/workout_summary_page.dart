import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/utils/format.dart';
import '../../../combat/domain/combat_engine.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../domain/rep_counter.dart';

class WorkoutSummaryPage extends StatelessWidget {
  const WorkoutSummaryPage({super.key, required this.reps, this.dungeon});

  /// Nunca vazia.
  final List<RepEvent> reps;

  /// Nulo no treino livre.
  final DungeonState? dungeon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final averageMs =
        reps.map((r) => r.duration.inMilliseconds).reduce((a, b) => a + b) /
        reps.length;
    final average = formatDecimal(averageMs / 1000);
    final best = (reps.map((r) => r.amplitude).reduce(max) * 100).round();

    final run = dungeon;
    final (title, subtitle) = switch (run) {
      null => ('TREINO CONCLUÍDO', null),
      DungeonState(completed: true) => (
        'VITÓRIA!',
        '${run.dungeon.name} conquistada',
      ),
      DungeonState(:final battle) when battle.defeated => (
        'A LUTA CONTINUA',
        '${battle.enemy.name} caiu, mas ainda há salas pela frente',
      ),
      DungeonState(:final battle) => (
        'A LUTA CONTINUA',
        'Sala ${run.roomIndex + 1} de ${run.dungeon.rooms.length}: '
            '${battle.enemy.name} resistiu com '
            '${formatDecimal(battle.hp)} de vida',
      ),
    };
    final hits = run?.allHits ?? const <Hit>[];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/sala-goblin-boss.webp',
            fit: BoxFit.cover,
          ),
          const ColoredBox(color: Color(0xB3121212)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: run == null ? 28 : 38,
                        color: run?.completed ?? false
                            ? const Color(0xFFFFD54A)
                            : theme.colorScheme.secondary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      '${reps.length}',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 136,
                        height: 1.15,
                        shadows: [
                          Shadow(
                            color: theme.colorScheme.primary,
                            blurRadius: 32,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      reps.length == 1 ? 'flexão' : 'flexões',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 40),
                    Row(
                      children: [
                        _Stat(value: '$average s', label: 'Tempo por flexão'),
                        const SizedBox(width: 16),
                        _Stat(value: '$best%', label: 'Melhor amplitude'),
                      ],
                    ),
                    if (hits.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _Stat(
                            value: formatDecimal(
                              hits.map((h) => h.damage).reduce(max),
                            ),
                            label: 'Golpe mais forte',
                          ),
                          const SizedBox(width: 16),
                          _Stat(
                            value: '${hits.where((h) => h.critical).length}',
                            label: 'Críticos',
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('CONTINUAR'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
