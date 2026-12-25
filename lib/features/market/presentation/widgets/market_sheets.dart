import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../items/domain/item.dart';
import '../../../items/presentation/widgets/item_tile.dart';
import '../../domain/market.dart';

/// O que a pessoa decidiu fazer com o item.
sealed class Sale {
  const Sale();
}

class ToMerchant extends Sale {
  const ToMerchant();
}

class Announce extends Sale {
  const Announce(this.price);

  final int price;
}

Future<T?> _show<T>(BuildContext context, List<Widget> children) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );

/// Verdadeiro se a pessoa confirmou a compra.
Future<bool?> showOffer(BuildContext context, Offer offer, Market market) {
  final missing = offer.price - market.gold;
  return _show(context, [
    ItemSummary(offer.item, iconSize: 84),
    const SizedBox(height: 18),
    _Line('Vendedor', offer.seller),
    _Line(
      'Costuma sair por',
      '${Market.usualPrice(offer.item.rarity)} de ouro',
    ),
    _Line(
      missing > 0 ? 'Você tem' : 'Depois da compra',
      '${missing > 0 ? market.gold : -missing} de ouro',
    ),
    const SizedBox(height: 18),
    Builder(
      builder: (context) => ElevatedButton(
        onPressed: missing > 0 || market.bagFull
            ? null
            : () => Navigator.of(context).pop(true),
        child: Text(
          market.bagFull
              ? 'MOCHILA CHEIA'
              : missing > 0
              ? 'FALTAM $missing DE OURO'
              : 'COMPRAR POR ${offer.price}',
        ),
      ),
    ),
  ]);
}

/// Verdadeiro se a pessoa confirmou o visual.
Future<bool?> showLook(
  BuildContext context,
  Outfit look,
  Market market, {
  required Widget preview,
}) {
  final price = Market.lookPrice(look);
  final missing = price - market.gold;
  return _show(context, [
    SizedBox(height: 220, child: Center(child: preview)),
    const SizedBox(height: 12),
    Builder(
      builder: (context) => Text(
        look.label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ),
    const SizedBox(height: 12),
    const _Line('Efeito na luta', 'Nenhum'),
    _Line(
      missing > 0 ? 'Você tem' : 'Depois da compra',
      '${missing > 0 ? market.gold : -missing} de ouro',
    ),
    const SizedBox(height: 18),
    Builder(
      builder: (context) => ElevatedButton(
        onPressed: missing > 0 ? null : () => Navigator.of(context).pop(true),
        child: Text(
          missing > 0 ? 'FALTAM $missing DE OURO' : 'COMPRAR POR $price',
        ),
      ),
    ),
  ]);
}

/// Nulo se a pessoa desistiu.
Future<Sale?> showSale(BuildContext context, Item item) => _show(context, [
  ItemSummary(item, iconSize: 84),
  const SizedBox(height: 18),
  if (item.bound)
    Builder(
      builder: (context) => Row(
        children: [
          const Icon(Icons.lock_outline, color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Veio de missão, por isso é só seu e não pode ser vendido.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    )
  else
    _SaleOptions(item.rarity),
]);

class _SaleOptions extends StatefulWidget {
  const _SaleOptions(this.rarity);

  final Rarity rarity;

  @override
  State<_SaleOptions> createState() => _SaleOptionsState();
}

class _SaleOptionsState extends State<_SaleOptions> {
  late int _price = Market.usualPrice(widget.rarity);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rarity = widget.rarity;
    final (low, high) = (Market.minPrice(rarity), Market.maxPrice(rarity));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Seu preço', style: text.labelLarge)),
            GoldAmount(_price, size: 22),
          ],
        ),
        Slider(
          value: _price.toDouble(),
          min: low.toDouble(),
          max: high.toDouble(),
          divisions: Market.priceSteps,
          activeColor: AppColors.gold,
          inactiveColor: AppColors.line,
          semanticFormatterCallback: (value) => '${value.round()} de ouro',
          onChanged: (value) => setState(() => _price = value.round()),
        ),
        _Line('Costuma sair por', '${Market.usualPrice(rarity)} de ouro'),
        _Line(
          'Você recebe, sem a taxa de ${Market.feePercent}%',
          '${Market.payoutOf(_price)} de ouro',
        ),
        const _Line('Fica à venda por', '${Market.listingDays} dias'),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(Announce(_price)),
          child: Text('ANUNCIAR POR $_price'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(const ToMerchant()),
          child: Text(
            'Vender já ao mercador por ${Market.merchantPrice(rarity)}',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: WholeWords(
              child: Text(
                label,
                style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.3),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: text.labelLarge?.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}
