import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../progress/domain/progress.dart';

/// Dias treinados na semana.
class TrainingWeek extends StatelessWidget {
  const TrainingWeek({super.key, required this.goal, required this.progress});

  final int goal;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    final now = DateTime.now();
    final today = now.weekday - 1;
    final trained = progress.trainedThisWeek(now);
    final streak = progress.streak(now, daysPerWeek: goal);
    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_outlined,
                color: AppColors.fire,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: WholeWords(
                  child: Text(switch (streak) {
                    0 => 'Comece a sequência',
                    1 => 'Sequência: 1 treino',
                    _ => 'Sequência: $streak treinos',
                  }, style: text.labelLarge?.copyWith(fontSize: 15)),
                ),
              ),
              Expanded(
                flex: 2,
                child: WholeWords(
                  child: Text(
                    '${trained.length} de $goal na semana',
                    textAlign: TextAlign.right,
                    style: small,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, day) in 'STQQSSD'.split('').indexed)
                  Expanded(
                    child: Column(
                      children: [
                        Text(day, style: small),
                        const SizedBox(height: 6),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: trained.contains(i)
                                ? AppColors.fire
                                : i == today
                                ? null
                                : AppColors.raised,
                            border: i == today
                                ? Border.all(color: AppColors.ice, width: 2)
                                : null,
                          ),
                          child: trained.contains(i)
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: AppColors.ink,
                                )
                              : null,
                        ),
                      ],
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
