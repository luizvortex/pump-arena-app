import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../domain/change.dart';
import '../../domain/progress.dart';

/// O que o treino rendeu, com a barra de XP enchendo.
class GainCard extends StatelessWidget {
  const GainCard(this.gain, {super.key});

  final Gain gain;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 14, height: 1.4);
    final leveledUp = gain.levels > 0;
    return SurfaceCard(
      border: leveledUp ? AppColors.gold : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leveledUp) ...[
            Text(
              'SUBIU DE NÍVEL!',
              style: text.displayLarge?.copyWith(
                fontSize: 30,
                color: AppColors.gold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '+${gain.points} pontos para distribuir no Perfil',
              style: text.labelLarge?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 14),
          ],
          TweenAnimationBuilder(
            tween: Tween(
              begin: gain.before.xp.toDouble(),
              end: gain.after.xp.toDouble(),
            ),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 1400),
            curve: Curves.easeInOutCubic,
            builder: (context, xp, _) {
              final level = Progress.levelAt(xp.round());
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Nível ${level.number}',
                          style: text.labelLarge,
                        ),
                      ),
                      Text(
                        '+${gain.xp} XP',
                        style: text.labelLarge?.copyWith(color: AppColors.ice),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Meter(level.xp / level.needed, height: 9),
                  const SizedBox(height: 8),
                  Text(
                    'Faltam ${level.needed - level.xp} XP para o nível '
                    '${level.number + 1}',
                    style: small,
                  ),
                ],
              );
            },
          ),
          if (gain.held < 0) ...[
            const SizedBox(height: 8),
            Text(
              '${-gain.held} XP guardados da rotina foram liberados',
              style: text.labelLarge?.copyWith(
                fontSize: 15,
                color: AppColors.fire,
              ),
            ),
          ],
          if (gain.gold > 0) ...[
            const SizedBox(height: 8),
            Text(
              '+${gain.gold} de ouro',
              style: text.labelLarge?.copyWith(color: AppColors.gold),
            ),
          ],
          for (final milestone in gain.milestones)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 20, color: AppColors.good),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      milestone.label,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          for (final MapEntry(:key, :value) in gain.attributes.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '+$value ${key.label}',
                style: text.labelLarge?.copyWith(color: AppColors.fire),
              ),
            ),
          if (gain.overLimit) ...[
            const SizedBox(height: 10),
            Text(
              'Você chegou ao limite de XP de hoje. Descansar também faz '
              'parte.',
              style: small,
            ),
          ],
        ],
      ),
    );
  }
}
