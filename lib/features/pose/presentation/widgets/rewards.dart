import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../items/presentation/widgets/item_tile.dart';

/// O que o andar vencido rende.
class Rewards extends StatelessWidget {
  const Rewards({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget gain(String value, String label, Color color) => Expanded(
      child: SurfaceCard(
        child: Row(
          children: [
            Text(
              value,
              style: text.labelLarge?.copyWith(fontSize: 19, color: color),
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(label, style: text.labelLarge)),
          ],
        ),
      ),
    );
    return Column(
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Nível ${Sample.level}',
                      style: text.labelLarge,
                    ),
                  ),
                  Text(
                    '+${Sample.rewardXp} XP',
                    style: text.labelLarge?.copyWith(color: AppColors.ice),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Meter(1 - Sample.rewardLeft / Sample.levelXp, height: 9),
              const SizedBox(height: 6),
              Text(
                'Faltam ${Sample.rewardLeft} XP para o nível ${Sample.level + 1}',
                style: text.bodyLarge?.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            gain('+1', 'Força', AppColors.fire),
            const SizedBox(width: 12),
            gain('+${Sample.rewardGold}', 'Ouro', AppColors.gold),
          ],
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          border: Sample.drop.rarity.color,
          child: const ItemSummary(Sample.drop),
        ),
        const SizedBox(height: 14),
        const SampleNotice(),
      ],
    );
  }
}
