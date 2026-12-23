import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../items/presentation/widgets/item_tile.dart';

/// Item do andar vencido, ainda de exemplo.
class SampleRewards extends StatelessWidget {
  const SampleRewards({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SurfaceCard(
          border: Sample.drop.rarity.color,
          child: const ItemSummary(Sample.drop),
        ),
        const SizedBox(height: 14),
        const SampleNotice(text: 'O item ainda é de exemplo'),
      ],
    );
  }
}
