import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../progress/domain/progress.dart';
import '../../domain/first_mission.dart';
import 'rank_emblem.dart';

/// Caminho até o rank ser revelado.
class FirstMissionsCard extends StatelessWidget {
  const FirstMissionsCard(this.progress, {super.key, this.onOpen});

  final Progress progress;

  /// Mostra só o resumo, que leva à lista. Sem ele, mostra a lista.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    final done = FirstMission.countDone(progress);
    final goal = FirstMission.values.length;
    final card = SurfaceCard(
      border: AppColors.ice.withValues(alpha: 0.45),
      child: Column(
        children: [
          Row(
            children: [
              const RankEmblem(null),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: WholeWords(
                            child: Text(
                              'Revele seu rank',
                              style: text.labelLarge,
                            ),
                          ),
                        ),
                        Text(
                          '$done de $goal',
                          style: text.labelLarge?.copyWith(
                            fontSize: 14,
                            color: AppColors.ice,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text('Cumpra as missões iniciais.', style: small),
                    const SizedBox(height: 9),
                    Meter(done / goal),
                  ],
                ),
              ),
              if (onOpen != null)
                const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
          if (onOpen == null) ...[
            const SizedBox(height: 8),
            for (final mission in FirstMission.values)
              _line(text, mission, mission.isDone(progress)),
          ],
        ],
      ),
    );
    if (onOpen == null) return card;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: card,
      ),
    );
  }

  Widget _line(TextTheme text, FirstMission mission, bool done) => Semantics(
    checked: done,
    child: Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(
            done ? Icons.check : mission.icon,
            size: 20,
            color: done ? AppColors.good : AppColors.muted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mission.label,
              style: text.bodyLarge?.copyWith(
                fontSize: 15,
                height: 1.3,
                color: done ? AppColors.good : AppColors.text,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
