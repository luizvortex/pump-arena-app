import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../market/domain/market.dart';
import '../../domain/item.dart';
import 'item_tile.dart';

/// Itens guardados e o que cada cor de borda quer dizer.
class BagView extends StatelessWidget {
  const BagView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Mochila',
          trailing: Text(
            '${Sample.bag.length} de ${Market.bagSize}',
            style: text.bodyLarge?.copyWith(fontSize: 14),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final item in Sample.bag)
              ItemTile(slot: item.slot, item: item),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final rarity in Rarity.values)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: rarity.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rarity.label,
                    style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 22),
        const SampleNotice(text: 'Os itens ainda são de exemplo'),
      ],
    );
  }
}
