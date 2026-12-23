import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/change.dart';

/// Comemora baú aberto, meta da semana ou nível novo.
Future<void> showChange(BuildContext context, Change change) =>
    showDialog<void>(
      context: context,
      builder: (context) => _ChangeDialog(change),
    );

class _ChangeDialog extends StatelessWidget {
  const _ChangeDialog(this.change);

  final Change change;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final leveledUp = change.levels > 0;
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.gold, width: 2),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              switch (change.milestones.lastOrNull) {
                _ when leveledUp => Icons.keyboard_double_arrow_up,
                Milestone.protein => Icons.restaurant,
                _ => Icons.inventory_2,
              },
              size: 64,
              color: AppColors.gold,
            ),
            const SizedBox(height: 14),
            Text(
              leveledUp
                  ? 'NÍVEL ${change.after.level.number}!'
                  : change.milestones.last.label.toUpperCase(),
              textAlign: TextAlign.center,
              style: text.displayLarge?.copyWith(
                fontSize: 34,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 10),
            if (leveledUp) ...[
              Text(
                '+${change.points} pontos para distribuir no Perfil',
                textAlign: TextAlign.center,
                style: text.labelLarge,
              ),
              for (final milestone in change.milestones)
                Text(milestone.label, style: text.bodyLarge),
              const SizedBox(height: 6),
            ],
            if (change.xp > 0)
              Text(
                '+${change.xp} XP',
                style: text.titleLarge?.copyWith(color: AppColors.ice),
              ),
            if (change.held > 0)
              Text(
                '+${change.held} XP guardados.\nTreine para liberar.',
                textAlign: TextAlign.center,
                style: text.labelLarge?.copyWith(color: AppColors.fire),
              ),
            if (change.gold > 0)
              Text(
                '+${change.gold} de ouro',
                style: text.titleLarge?.copyWith(color: AppColors.gold),
              ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CONTINUAR'),
            ),
          ],
        ),
      ),
    );
  }
}
