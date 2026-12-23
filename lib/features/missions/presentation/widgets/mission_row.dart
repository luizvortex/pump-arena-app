import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../domain/mission.dart';

/// Missão com barra de progresso.
class MissionRow extends StatelessWidget {
  const MissionRow(this.mission, {super.key});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final complete = mission.complete;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: MergeSemantics(
        child: Row(
          children: [
            IconTile(
              complete ? Icons.check : mission.icon,
              color: complete ? AppColors.good : mission.color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          mission.title,
                          style: text.labelLarge?.copyWith(fontSize: 15),
                        ),
                      ),
                      MissionPrize(mission),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Meter(
                          mission.done / mission.goal,
                          color: complete ? AppColors.good : AppColors.ice,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${mission.done} de ${mission.goal}',
                        style: text.bodyLarge?.copyWith(
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hábito que se marca com um toque.
class HabitCard extends StatelessWidget {
  const HabitCard(this.mission, {super.key, required this.onMark});

  final Mission mission;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final complete = mission.complete;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconTile(
              complete ? Icons.check : mission.icon,
              color: complete ? AppColors.good : mission.color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mission.title,
                    style: text.labelLarge?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mission.note ?? mission.progress,
                    style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (mission.countable && !complete)
              IconButton.outlined(
                onPressed: onMark,
                tooltip: 'Somar em ${mission.title}',
                icon: const Icon(Icons.add),
                color: AppColors.ice,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(48),
                  side: const BorderSide(color: AppColors.ice, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )
            else
              MissionPrize(mission),
          ],
        ),
      ),
    );
  }
}

class MissionPrize extends StatelessWidget {
  const MissionPrize(this.mission, {super.key});

  final Mission mission;

  @override
  Widget build(BuildContext context) => Text(
    '+${mission.xp} XP',
    style: Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 13,
      color: mission.complete ? AppColors.good : AppColors.gold,
    ),
  );
}
