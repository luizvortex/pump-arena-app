import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../domain/progress.dart';

/// Avisa que a rotina passou do limite de quem não treina, e como liberar.
class HeldXpCard extends StatelessWidget {
  const HeldXpCard(this.progress, {super.key, required this.onTrain});

  final Progress progress;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTrain,
        child: SurfaceCard(
          border: AppColors.fire.withValues(alpha: 0.6),
          child: Row(
            children: [
              const IconTile(
                Icons.lock_outline,
                color: AppColors.fire,
                size: 56,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${progress.heldXp} XP guardados',
                      style: text.labelLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'A rotina sozinha leva até o nível '
                      '${Progress.routineLevel}. Treine para liberar.',
                      style: text.bodyLarge?.copyWith(
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
