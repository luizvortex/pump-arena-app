import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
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
    final text = Theme.of(context).textTheme;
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

    final won = run?.completed ?? false;
    final color = won
        ? AppColors.gold
        : run?.lost ?? false
        ? AppColors.danger
        : AppColors.ice;
    final gap = SizedBox(height: hits.isEmpty ? 0 : 10);

    return GamePage(
      action: GameButton(
        title: 'CONTINUAR',
        onTap: () => Navigator.of(context).pop(),
      ),
      children: [
        WholeWords(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(
              fontSize: won ? 52 : 32,
              color: color,
              shadows: [
                if (won)
                  Shadow(color: color.withValues(alpha: 0.6), blurRadius: 24),
              ],
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 15),
          ),
        ],
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${reps.length}',
            style: text.displayLarge?.copyWith(
              fontSize: 136,
              height: 1.15,
              shadows: const [Shadow(color: AppColors.ice, blurRadius: 32)],
            ),
          ),
        ),
        WholeWords(
          child: Text(
            switch (counts.keys.toList()) {
              [final only] => reps.length == 1 ? only.singular : only.plural,
              _ => [
                for (final MapEntry(:key, :value) in counts.entries)
                  key.count(value),
              ].join('  ·  '),
            }.toUpperCase(),
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(fontSize: 26),
          ),
        ),
        const SizedBox(height: 18),
        if (recorded)
          FutureBuilder(
            future: gain,
            builder: (context, saved) => switch (saved.data) {
              final gain? => GainCard(gain),
              _ when saved.connectionState == ConnectionState.done => Text(
                'Não foi possível guardar este treino.',
                textAlign: TextAlign.center,
                style: text.bodyLarge,
              ),
              // A leitura é local e dura um instante.
              _ => const SizedBox(height: 110),
            },
          )
        else
          Text(
            'Demonstração: este treino não rende XP.',
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
        const SizedBox(height: 10),
        TileRow([
          _Stat(value: '$average s', label: 'por repetição'),
          _Stat(value: '$best%', label: 'melhor amplitude'),
        ]),
        gap,
        if (hits.isNotEmpty)
          TileRow([
            _Stat(
              value: formatDecimal(hits.map((h) => h.damage).reduce(max)),
              label: 'golpe mais forte',
            ),
            _Stat(
              value: '${hits.where((h) => h.critical).length}',
              label: 'críticos',
            ),
          ]),
        if (won) ...[const SizedBox(height: 14), const SampleRewards()],
        if (diagnostic case final diagnostic?
            when kDebugMode && !diagnostic.isEmpty) ...[
          const SizedBox(height: 24),
          DiagnosticCard(diagnostic),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Text(value, style: text.displayLarge?.copyWith(fontSize: 26)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
          ),
        ],
      ),
    );
  }
}
