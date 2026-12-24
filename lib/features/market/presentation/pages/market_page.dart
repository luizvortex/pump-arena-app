import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../items/domain/item.dart';
import '../../domain/market.dart';
import '../widgets/market_item_card.dart';
import '../widgets/market_scene.dart';
import '../widgets/market_sheets.dart';

/// Compra e venda de itens entre Caçadores, em ouro.
class MarketPage extends StatefulWidget {
  const MarketPage({super.key, required this.market, required this.onChanged});

  final Market market;
  final ValueChanged<Market> onChanged;

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  bool _selling = false;

  /// Nulo mostra todos os tipos.
  ItemSlot? _slot;

  /// Resposta do mercador ao último negócio.
  String? _reply;

  void _close(Market market, String reply) {
    widget.onChanged(market);
    setState(() => _reply = reply);
  }

  Future<void> _buy(Offer offer) async {
    final market = widget.market;
    if (await showOffer(context, offer, market) != true || !mounted) return;
    _close(market.buy(offer), 'Boa escolha. ${offer.item.name} é seu!');
  }

  Future<void> _sell(Item item) async {
    final market = widget.market;
    final sale = await showSale(context, item);
    if (!mounted) return;
    switch (sale) {
      case null:
        return;
      case ToMerchant():
        _close(
          market.sellToMerchant(item),
          'Fechado! ${Market.merchantPrice(item.rarity)} de ouro na mão.',
        );
      case Announce(:final price):
        _close(
          market.announce(item, price, DateTime.now()),
          'Anunciado por $price. Agora é esperar um comprador.',
        );
    }
  }

  void _cancel(Listing listing) {
    if (widget.market.bagFull) {
      setState(() => _reply = 'Sua mochila está cheia. Abra espaço antes.');
      return;
    }
    _close(widget.market.cancel(listing), 'Sem problema. O item voltou.');
  }

  @override
  Widget build(BuildContext context) {
    final market = widget.market;
    return Stack(
      children: [
        Positioned.fill(child: MarketBackdrop(selling: _selling)),
        TabBody(
          children: [
            TabTitle('MERCADO', gold: market.gold),
            MarketScene(
              line:
                  _reply ??
                  (_selling
                      ? 'O que você trouxe? Eu pago na hora.'
                      : 'Chegue mais! Tudo achado em portal.'),
            ),
            Segments(
              labels: const ['Comprar', 'Vender'],
              selected: _selling ? 1 : 0,
              onChanged: (part) => setState(() {
                _selling = part == 1;
                _slot = null;
                _reply = null;
              }),
            ),
            const SizedBox(height: 12),
            const SampleNotice(
              text: 'Mercado de teste: o seu ouro não é usado aqui',
            ),
            if (_selling) ..._mine(market) else ..._offers(market),
          ],
        ),
      ],
    );
  }

  List<Widget> _offers(Market market) {
    final offers = [
      for (final offer in market.offers)
        if (_slot == null || offer.item.slot == _slot) offer,
    ];
    return [
      const SizedBox(height: 14),
      _SlotFilter(
        // Só os tipos que têm oferta.
        slots: {for (final offer in market.offers) offer.item.slot},
        selected: _slot,
        onChanged: (slot) => setState(() => _slot = slot),
      ),
      const SizedBox(height: 14),
      if (offers.isEmpty)
        const _Empty('Tudo vendido. Volte mais tarde.')
      else
        MarketGrid([
          for (final offer in offers)
            MarketItemCard(
              offer.item,
              price: offer.price,
              affordable: market.gold >= offer.price,
              onTap: () => _buy(offer),
            ),
        ]),
    ];
  }

  List<Widget> _mine(Market market) => [
    if (market.listings.isNotEmpty) ...[
      const SectionTitle('Seus anúncios'),
      const SizedBox(height: 12),
      for (final listing in market.listings)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ListingRow(listing, onCancel: () => _cancel(listing)),
        ),
    ],
    SectionTitle(
      'Sua mochila',
      trailing: Text(
        '${market.bag.length} de ${Market.bagSize}',
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
      ),
    ),
    const SizedBox(height: 12),
    if (market.bag.isEmpty)
      const _Empty('Nada para vender por enquanto.')
    else
      MarketGrid([
        for (final item in market.bag)
          MarketItemCard(item, onTap: () => _sell(item)),
      ]),
  ];
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}

/// Escolhe um tipo de item; tocar de novo volta a mostrar todos.
class _SlotFilter extends StatelessWidget {
  const _SlotFilter({
    required this.slots,
    required this.selected,
    required this.onChanged,
  });

  final Set<ItemSlot> slots;
  final ItemSlot? selected;
  final ValueChanged<ItemSlot?> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final slot in [null, ...ItemSlot.values.where(slots.contains)])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(slot?.label ?? 'Todos'),
              selected: slot == selected,
              showCheckmark: false,
              onSelected: (on) => onChanged(on ? slot : null),
            ),
          ),
      ],
    ),
  );
}
