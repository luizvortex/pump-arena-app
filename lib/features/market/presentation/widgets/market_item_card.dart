import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../items/domain/item.dart';
import '../../../items/presentation/widgets/item_icon.dart';
import '../../domain/market.dart';

/// Cartões em [columns] por linha; um a menos com letra grande.
class MarketGrid extends StatelessWidget {
  const MarketGrid(this.cards, {super.key, this.columns = 2});

  final List<Widget> cards;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(10) > 12.5;
    final columns = this.columns - (large ? 1 : 0);
    final gap = this.columns > 2 ? 8.0 : 12.0;
    return Column(
      children: [
        for (var i = 0; i < cards.length; i += columns)
          Padding(
            padding: EdgeInsets.only(bottom: gap),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) SizedBox(width: gap),
                    Expanded(
                      child: j < cards.length ? cards[j] : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Item exposto na barraca. Sem [price], é um item de quem joga.
class MarketItemCard extends StatelessWidget {
  const MarketItemCard(
    this.item, {
    super.key,
    required this.onTap,
    this.price,
    this.affordable = true,
  });

  final Item item;
  final VoidCallback onTap;
  final int? price;
  final bool affordable;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = item.rarity.color;
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.94),
        clipBehavior: Clip.antiAlias,
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.9,
                    colors: [
                      color.withValues(alpha: 0.42),
                      color.withValues(alpha: 0.05),
                    ],
                  ),
                ),
                child: ItemIcon(item.slot, size: 54),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.rarity.label.toUpperCase(),
                      style: text.labelLarge?.copyWith(
                        fontSize: 12,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.name,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    if (price case final price?)
                      Opacity(
                        opacity: affordable ? 1 : 0.55,
                        child: GoldAmount(price),
                      )
                    else
                      _Status(
                        item.bound ? Icons.lock_outline : Icons.sell_outlined,
                        item.bound ? 'Vinculado' : 'Vender',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Produto da loja: arte, nome e o preço em uma tecla.
class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.art,
    required this.name,
    required this.price,
    required this.color,
    required this.onTap,
    this.free = false,
  });

  final Widget art;
  final String name;
  final Widget price;
  final Color color;

  /// Nulo quando já é da pessoa ou acabou.
  final VoidCallback? onTap;

  /// De graça: a tecla fica verde.
  final bool free;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Material(
      color: AppColors.surface.withValues(alpha: 0.96),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 92,
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.8,
                  colors: [
                    color.withValues(alpha: 0.4),
                    color.withValues(alpha: 0),
                  ],
                ),
              ),
              child: art,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 6, 9, 8),
                child: WholeWords(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
            Container(
              height: 34,
              margin: const EdgeInsets.fromLTRB(7, 0, 7, 8),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: free ? AppColors.good : AppColors.raised,
                borderRadius: BorderRadius.circular(9),
              ),
              child: FittedBox(fit: BoxFit.scaleDown, child: price),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Status extends StatelessWidget {
  const _Status(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 17, color: AppColors.muted),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
        ),
      ),
    ],
  );
}

/// Anúncio de quem joga, à espera de comprador.
class ListingRow extends StatelessWidget {
  const ListingRow(this.listing, {super.key, required this.onCancel});

  final Listing listing;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = listing.daysLeft(DateTime.now());
    return SurfaceCard(
      border: listing.item.rarity.color.withValues(alpha: 0.5),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      child: Row(
        children: [
          ItemIcon(listing.item.slot, color: listing.item.rarity.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.item.name,
                  style: text.labelLarge?.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  '${listing.price} de ouro · '
                  '${days == 1 ? 'falta 1 dia' : 'faltam $days dias'}',
                  style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onCancel,
            tooltip: 'Cancelar anúncio',
            icon: const Icon(Icons.close, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
