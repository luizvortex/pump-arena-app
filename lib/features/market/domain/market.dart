import '../../items/domain/item.dart';

/// Item à venda por outro Caçador.
class Offer {
  const Offer(this.item, this.price, {required this.seller});

  final Item item;
  final int price;
  final String seller;
}

/// Anúncio feito por quem joga.
class Listing {
  const Listing(this.item, this.price, {required this.until});

  final Item item;
  final int price;
  final DateTime until;

  /// O que chega a quem vendeu, já sem a taxa.
  int get payout => Market.payoutOf(price);

  int daysLeft(DateTime now) =>
      (until.difference(now).inHours / 24).ceil().clamp(0, Market.listingDays);
}

/// Compra e venda de itens em ouro. Os valores de equilíbrio ficam aqui.
class Market {
  const Market({
    required this.gold,
    this.offers = const [],
    this.bag = const [],
    this.listings = const [],
  });

  static const bagSize = 30;
  static const listingDays = 7;

  /// Taxa da venda entre Caçadores. O ouro dela some do jogo.
  static const feePercent = 10;

  /// O mercador compra na hora, mas paga menos que o menor anúncio.
  static const merchantPercent = 40;

  /// Pontos entre o menor e o maior preço de um anúncio.
  static const priceSteps = 30;

  final int gold;
  final List<Offer> offers;
  final List<Item> bag;
  final List<Listing> listings;

  /// Por quanto um item desta raridade costuma sair.
  static int usualPrice(Rarity rarity) => switch (rarity) {
    Rarity.common => 40,
    Rarity.uncommon => 120,
    Rarity.rare => 480,
    Rarity.epic => 1500,
    Rarity.legendary => 4200,
    Rarity.mythic => 9000,
  };

  /// Metade e dobro do preço comum. A faixa evita golpe e ouro passado de
  /// uma conta para outra com a desculpa de uma venda.
  static int minPrice(Rarity rarity) => usualPrice(rarity) ~/ 2;
  static int maxPrice(Rarity rarity) => usualPrice(rarity) * 2;

  static int merchantPrice(Rarity rarity) =>
      usualPrice(rarity) * merchantPercent ~/ 100;

  static int payoutOf(int price) => price * (100 - feePercent) ~/ 100;

  bool get bagFull => bag.length >= bagSize;

  Market _with({
    int? gold,
    List<Offer>? offers,
    List<Item>? bag,
    List<Listing>? listings,
  }) => Market(
    gold: gold ?? this.gold,
    offers: offers ?? this.offers,
    bag: bag ?? this.bag,
    listings: listings ?? this.listings,
  );

  /// Tira só um, mesmo que haja itens iguais.
  static List<T> _without<T>(List<T> list, T value) => [...list]..remove(value);

  /// Não faz nada se o ouro não basta, a mochila está cheia ou a oferta já
  /// saiu.
  Market buy(Offer offer) =>
      gold < offer.price || bagFull || !offers.contains(offer)
      ? this
      : _with(
          gold: gold - offer.price,
          offers: _without(offers, offer),
          bag: [...bag, offer.item],
        );

  bool _canSell(Item item) => !item.bound && bag.contains(item);

  Market sellToMerchant(Item item) => !_canSell(item)
      ? this
      : _with(
          gold: gold + merchantPrice(item.rarity),
          bag: _without(bag, item),
        );

  Market announce(Item item, int price, DateTime now) =>
      !_canSell(item) ||
          price < minPrice(item.rarity) ||
          price > maxPrice(item.rarity)
      ? this
      : _with(
          bag: _without(bag, item),
          listings: [
            ...listings,
            Listing(
              item,
              price,
              until: now.add(const Duration(days: listingDays)),
            ),
          ],
        );

  /// O item volta para a mochila.
  Market cancel(Listing listing) => bagFull || !listings.contains(listing)
      ? this
      : _with(
          bag: [...bag, listing.item],
          listings: _without(listings, listing),
        );
}
