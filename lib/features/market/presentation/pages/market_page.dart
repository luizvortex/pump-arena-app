import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../items/domain/item.dart';
import '../../../items/presentation/widgets/item_tile.dart';

/// Compra e venda de itens entre Caçadores, em ouro.
class MarketPage extends StatefulWidget {
  const MarketPage({super.key, required this.gold});

  final int gold;

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  int _part = 0;

  @override
  Widget build(BuildContext context) => TabBody(
    children: [
      TabTitle('MERCADO', gold: widget.gold),
      const SizedBox(height: 14),
      Segments(
        labels: const ['Comprar', 'Vender'],
        selected: _part,
        onChanged: (part) => setState(() => _part = part),
      ),
      const SizedBox(height: 16),
      if (_part == 0)
        for (final (item, price) in Sample.offers)
          _row(item, trailing: GoldChip(price))
      else
        for (final item in Sample.bag)
          _row(item, trailing: const Icon(Icons.sell_outlined)),
      const SizedBox(height: 10),
      const SampleNotice(text: 'O mercado ainda é um modelo de exemplo'),
    ],
  );

  Widget _row(Item item, {required Widget trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => SampleNotice.tell(context),
        child: SurfaceCard(
          border: item.rarity.color.withValues(alpha: 0.5),
          padding: const EdgeInsets.all(12),
          // Com letra grande, o preço vai para baixo do nome.
          child: MediaQuery.textScalerOf(context).scale(10) > 12.5
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [ItemSummary(item, iconSize: 56), trailing],
                )
              : Row(
                  children: [
                    Expanded(child: ItemSummary(item, iconSize: 56)),
                    const SizedBox(width: 10),
                    trailing,
                  ],
                ),
        ),
      ),
    ),
  );
}
