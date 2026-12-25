import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../../hunter/presentation/widgets/hunter_figure.dart';
import '../../../items/domain/item.dart';
import '../../../items/presentation/widgets/item_icon.dart';
import '../../domain/market.dart';
import '../widgets/market_item_card.dart';
import '../widgets/market_scene.dart';
import '../widgets/market_sheets.dart';

enum _Part {
  shop('Loja', 'Hoje tem coisa boa. Dá uma olhada!'),
  hunters('Caçadores', 'Chegue mais! Tudo achado em portal.'),
  sell('Vender', 'O que você trouxe? Eu pago na hora.');

  const _Part(this.label, this.greeting);

  final String label;
  final String greeting;
}

/// Loja do mercador e troca de itens entre Caçadores, em ouro.
class MarketPage extends StatefulWidget {
  const MarketPage({
    super.key,
    required this.market,
    required this.avatar,
    required this.onChanged,
  });

  final Market market;

  /// Quem prova os visuais.
  final Avatar avatar;
  final ValueChanged<Market> onChanged;

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  _Part _part = _Part.shop;

  /// Nulo mostra todos os tipos.
  ItemSlot? _slot;

  /// Resposta do mercador ao último negócio.
  String? _reply;

  void _close(Market market, String reply) {
    widget.onChanged(market);
    setState(() => _reply = reply);
  }

  Future<void> _buy(Offer offer) async {
    final confirmed = await showOffer(context, offer, widget.market);
    if (confirmed != true || !mounted) return;
    // O dia pode ter virado com a folha aberta: vale o mercado de agora.
    final market = widget.market.buy(offer);
    if (identical(market, widget.market)) {
      setState(() => _reply = 'Essa oferta já saiu. Veja as de hoje!');
      return;
    }
    _close(market, 'Boa escolha. ${offer.item.name} é seu!');
  }

  Future<void> _sell(Item item) async {
    final sale = await showSale(context, item);
    if (!mounted) return;
    final market = widget.market;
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

  Future<void> _buyLook(Outfit look) async {
    final confirmed = await showLook(
      context,
      look,
      widget.market,
      preview: HunterFigure(avatar: widget.avatar.copyWith(outfit: look)),
    );
    if (confirmed != true || !mounted) return;
    _close(widget.market.buyLook(look), '${look.label}? Caiu bem em você!');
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
        Positioned.fill(child: MarketBackdrop(selling: _part == _Part.sell)),
        TabBody(
          children: [
            TabTitle('MERCADO', gold: market.gold),
            MarketScene(line: _reply ?? _part.greeting),
            Segments(
              labels: [for (final part in _Part.values) part.label],
              selected: _part.index,
              onChanged: (i) => setState(() {
                _part = _Part.values[i];
                _slot = null;
                _reply = null;
              }),
            ),
            const SizedBox(height: 12),
            const SampleNotice(
              text: 'Mercado de teste: o seu ouro não é usado aqui',
            ),
            ...switch (_part) {
              _Part.shop => _shop(market),
              _Part.hunters => _offers(market),
              _Part.sell => _mine(market),
            },
          ],
        ),
      ],
    );
  }

  List<Widget> _shop(Market market) {
    final now = DateTime.now();
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    final text = Theme.of(context).textTheme;
    final small = text.labelLarge?.copyWith(
      fontSize: 12,
      color: AppColors.muted,
    );
    Text status(String label, Color color) => Text(
      label,
      style: text.labelLarge?.copyWith(fontSize: 13, color: color),
    );
    return [
      _ShopTitle(
        'OFERTAS DO DIA',
        trailing: Text(
          left.inHours >= 1
              ? 'Trocam em ${left.inHours} h'
              : 'Trocam em ${left.inMinutes + 1} min',
          style: small,
        ),
      ),
      MarketGrid(columns: 3, [
        ShopCard(
          art: const GameIcon(GameSymbol.chest, size: 62),
          name: 'Baú de ${Market.chestGold} de ouro',
          color: AppColors.good,
          free: !market.chestOpened,
          price: market.chestOpened
              ? status('Amanhã', AppColors.muted)
              : status('GRÁTIS', AppColors.ink),
          onTap: market.chestOpened
              ? null
              : () => _close(
                  market.openChest(),
                  'Mais ${Market.chestGold} de ouro. Amanhã tem de novo!',
                ),
        ),
        for (final deal in market.deals)
          ShopCard(
            art: ItemIcon(
              deal.item.slot,
              size: 50,
              color: deal.item.rarity.color,
            ),
            name: deal.item.name,
            color: deal.item.rarity.color,
            price: GoldAmount(deal.price),
            onTap: () => _buy(deal),
          ),
      ]),
      _ShopTitle('VISUAIS', trailing: Text('Só aparência', style: small)),
      MarketGrid(columns: 3, [
        for (final look in const [Outfit.armor, Outfit.cloak, Outfit.hoodie])
          ShopCard(
            art: _LookArt(widget.avatar.copyWith(outfit: look)),
            name: look.label,
            color: switch (look) {
              Outfit.armor => Rarity.legendary.color,
              Outfit.cloak => Rarity.epic.color,
              _ => Rarity.rare.color,
            },
            price: market.looks.contains(look)
                ? status('É seu', AppColors.good)
                : GoldAmount(Market.lookPrice(look)),
            onTap: market.looks.contains(look) ? null : () => _buyLook(look),
          ),
      ]),
      const _ShopTitle('ESPECIAL'),
      _ClassOffer(onTap: () => SampleNotice.tell(context)),
    ];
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

class _ShopTitle extends StatelessWidget {
  const _ShopTitle(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.displayLarge?.copyWith(fontSize: 23),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// O próprio Caçador com a roupa, da cintura para cima.
class _LookArt extends StatelessWidget {
  const _LookArt(this.avatar);

  final Avatar avatar;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: OverflowBox(
      alignment: Alignment.topCenter,
      maxHeight: 200,
      minHeight: 200,
      child: HunterFigure(avatar: avatar),
    ),
  );
}

class _ClassOffer extends StatelessWidget {
  const _ClassOffer({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Com letra bem grande, ao lado não sobra largura para o texto.
    final below = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final price = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        HunterClass.choicePrice,
        style: text.labelLarge?.copyWith(fontSize: 14, color: AppColors.ink),
      ),
    );
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: SurfaceCard(
          border: AppColors.fire,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const GameIcon(GameSymbol.swords, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWords(
                      child: Text(
                        'Escolher sua classe',
                        style: text.labelLarge?.copyWith(fontSize: 15),
                      ),
                    ),
                    const SizedBox(height: 2),
                    WholeWords(
                      child: Text(
                        [
                          for (final c in HunterClass.values) c.label,
                        ].join(', '),
                        style: text.bodyLarge?.copyWith(
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (below) ...[const SizedBox(height: 10), price],
                  ],
                ),
              ),
              if (!below) ...[const SizedBox(width: 10), price],
            ],
          ),
        ),
      ),
    );
  }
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
