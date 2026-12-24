import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/pages/ranked_path_page.dart';
import '../../../ranked/presentation/widgets/prize_icon.dart';
import '../pages/play_page.dart';
import 'play_parts.dart';

/// A torre contra outros Caçadores.
class RankedPanel extends StatelessWidget {
  const RankedPanel({
    super.key,
    required this.frame,
    required this.ranked,
    required this.exercise,
    required this.onExercise,
    required this.onDuel,
  });

  final PlayFrame frame;
  final Ranked ranked;
  final Exercise exercise;
  final ValueChanged<Exercise> onExercise;
  final VoidCallback onDuel;

  static String _name(Exercise exercise) =>
      '${exercise.singular[0].toUpperCase()}${exercise.singular.substring(1)}';

  Future<void> _pick(BuildContext context) async {
    final text = Theme.of(context).textTheme;
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Exercício do duelo', style: text.titleLarge),
              const SizedBox(height: 8),
              for (final option in Exercise.values)
                ListTile(
                  title: Text(_name(option), style: text.labelLarge),
                  trailing: option == exercise
                      ? const Icon(Icons.check, color: AppColors.ice)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(option),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onExercise(picked);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final next = ranked.next;
    final left = ranked.duelsLeft;
    return frame.build(
      context,
      background: Image.asset(
        'assets/game/story/4-torre.webp',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.6),
      ),
      bottom: [
        PlayTitle(above: 'TORRE RANQUEADA', title: 'ANDAR ${ranked.floor}'),
        const SizedBox(height: 12),
        SurfaceCard(
          border: AppColors.line,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            children: [
              Row(
                children: [
                  const GameIcon(GameSymbol.shield, size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          children: [
                            Text(
                              '${ranked.shields} escudos',
                              style: text.labelLarge?.copyWith(fontSize: 14),
                            ),
                            Text(
                              'Etapa ${ranked.stage} de '
                              '${Ranked.stagesPerFloor}',
                              style: text.bodyLarge?.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        _StageBar(ranked.climbed),
                      ],
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        PrizeIcon(next.prize, size: 34),
                        Text(
                          'faltam ${next.shields - ranked.shields}',
                          style: text.labelLarge?.copyWith(
                            fontSize: 12,
                            color: AppColors.ice,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              const SampleNotice(
                text: 'Números de exemplo: ainda não vale escudos',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PlayActions(
          left: GameTile(
            icon: const Icon(
              Icons.fitness_center,
              color: AppColors.fire,
              size: 30,
            ),
            label: _name(exercise),
            onTap: () => unawaited(_pick(context)),
          ),
          main: GameButton(
            title: left > 0 ? 'BATALHAR' : 'TREINAR',
            detail: left > 0
                ? 'Restam $left de ${Ranked.duelsPerDay} hoje'
                : 'A cota de hoje acabou',
            onTap: onDuel,
          ),
          right: GameTile(
            icon: const Icon(
              Icons.stairs_outlined,
              color: AppColors.ice,
              size: 30,
            ),
            label: 'Andares',
            onTap: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => RankedPathPage(ranked)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const PlayCaption('Itens e atributos não contam na ranqueada'),
      ],
    );
  }
}

/// O andar, dividido em etapas.
class _StageBar extends StatelessWidget {
  const _StageBar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Meter(value, height: 12),
      Positioned.fill(
        child: Row(
          children: [
            for (var i = 1; i < Ranked.stagesPerFloor; i++) ...[
              const Spacer(),
              const SizedBox(
                width: 2,
                height: 12,
                child: ColoredBox(color: AppColors.ink),
              ),
            ],
            const Spacer(),
          ],
        ),
      ),
    ],
  );
}
