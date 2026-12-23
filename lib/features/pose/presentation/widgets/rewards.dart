import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../items/presentation/widgets/item_tile.dart';

/// Ouro e item do andar vencido, ainda de exemplo.
class SampleRewards extends StatelessWidget {
  const SampleRewards({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        SurfaceCard(
          child: Row(
            children: [
              Expanded(child: Text('Ouro', style: text.labelLarge)),
              Text(
                '+${Sample.rewardGold}',
                style: text.labelLarge?.copyWith(
                  fontSize: 19,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          border: Sample.drop.rarity.color,
          child: const ItemSummary(Sample.drop),
        ),
        const SizedBox(height: 14),
        const SampleNotice(text: 'Ouro e item ainda são de exemplo'),
      ],
    );
  }
}
