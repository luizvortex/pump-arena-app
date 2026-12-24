import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../combat/domain/combat_engine.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../../progress/domain/change.dart';
import '../../../progress/presentation/widgets/gain_card.dart';
import '../../domain/exercise.dart';
import '../../domain/rep_counter.dart';
import '../../domain/session_recorder.dart';
import '../widgets/diagnostic_card.dart';
import '../widgets/rewards.dart';

class WorkoutSummaryPage extends StatelessWidget {
  const WorkoutSummaryPage({
    super.key,
    required this.reps,
    required this.gain,
    this.dungeon,
    this.recorded = true,
    this.diagnostic,
  });

  /// Nunca vazia.
  final List<RepEvent> reps;

  /// O que o treino rendeu; nulo se não deu para guardar.
  final Future<Gain?> gain;

  /// Falso na demonstração.
  final bool recorded;

  /// Nulo no treino livre.
  final DungeonState? dungeon;

  /// Só na versão de teste.
  final SessionRecorder? diagnostic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final averageMs =
        reps.map((r) => r.duration.inMilliseconds).reduce((a, b) => a + b) /
        reps.length;
    final average = formatDecimal(averageMs / 1000);
    final best = (reps.map((r) => r.amplitude).reduce(max) * 100).round();

    final counts = {
      for (final e in Exercise.values)
        if (reps.where((r) => r.exercise == e).length case final n when n > 0)
          e: n,
    };

    final run = dungeon;
    final (title, subtitle) = switch (run) {
      null => ('TREINO CONCLUÍDO', null),
      DungeonState(:final dungeon, :final defeated, :final floor)
          when dungeon.isDaily && defeated == floor.enemies.length =>
        ('PORTAL FECHADO!', 'Outro se abre amanhã, com outra regra.'),
      DungeonState(completed: true, isLastFloor: true) => (
        'VITÓRIA!',
        '${run.dungeon.name} conquistada',
      ),
      DungeonState(completed: true, :final floorIndex) => (
        'ANDAR ${floorIndex + 1} VENCIDO!',
        'O andar ${floorIndex + 2} está aberto.',
      ),
      DungeonState(lost: true, :final defeated, :final floor) => (
        'VOCÊ CAIU',
        '$defeated de ${floor.enemies.length} inimigos derrotados, e isso '
            'fica salvo. Respire e volte '
            '${run.dungeon.isDaily ? 'ainda hoje' : 'quando quiser'}, '
            'com a vida cheia.',
      ),
      // Saiu durante a queda do último: o andar já contou.
      DungeonState(:final defeated, :final floor, :final floorIndex)
          when defeated == floor.enemies.length =>
        ('ANDAR ${floorIndex + 1} VENCIDO!', null),
      DungeonState(:final defeated, :final floor) => (
        'PROGRESSO SALVO',
        '$defeated de ${floor.enemies.length} inimigos derrotados. '
            '${run.dungeon.isDaily ? 'Continue daqui até a meia-noite.' : 'Continue daqui quando quiser.'}',
      ),
    };
    final hits = run?.allHits ?? const <Hit>[];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/'
            '${run?.dungeon.floors.last.scene ?? 'sala-goblin-boss.webp'}',
            fit: BoxFit.cover,
          ),
          const ColoredBox(color: Color(0xCC07090F)),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displayLarge?.copyWith(
                              fontSize: run?.completed ?? false ? 34 : 28,
                              color: run?.completed ?? false
                                  ? AppColors.gold
                                  : run?.lost ?? false
                                  ? AppColors.danger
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
                            switch (counts.keys.toList()) {
                              [final only] =>
                                reps.length == 1 ? only.singular : only.plural,
                              _ => [
                                for (final MapEntry(:key, :value)
                                    in counts.entries)
                                  key.count(value),
                              ].join('  ·  '),
                            },
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 24),
                          if (recorded)
                            FutureBuilder(
                              future: gain,
                              builder: (context, saved) => switch (saved.data) {
                                final gain? => GainCard(gain),
                                _
                                    when saved.connectionState ==
                                        ConnectionState.done =>
                                  Text(
                                    'Não foi possível guardar este treino.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                // A leitura é local e dura um instante.
                                _ => const SizedBox(height: 110),
                              },
                            )
                          else
                            Text(
                              'Demonstração: este treino não rende XP.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge,
                            ),
                          const SizedBox(height: 12),
                          if (run?.completed ?? false) ...[
                            const SampleRewards(),
                            const SizedBox(height: 24),
                          ],
                          Row(
                            children: [
                              _Stat(
                                value: '$average s',
                                label: 'Tempo por repetição',
                              ),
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
                                  value:
                                      '${hits.where((h) => h.critical).length}',
                                  label: 'Críticos',
                                ),
                              ],
                            ),
                          ],
                          if (diagnostic case final diagnostic?
                              when kDebugMode && !diagnostic.isEmpty) ...[
                            const SizedBox(height: 24),
                            DiagnosticCard(diagnostic),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('CONTINUAR'),
                  ),
                ),
              ],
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
