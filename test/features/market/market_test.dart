import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/items/domain/item.dart';
import 'package:pump_arena/features/market/domain/market.dart';

const _ring = Item('Anel', ItemSlot.ring, Rarity.rare);
const _boots = Item('Botas', ItemSlot.boots, Rarity.common, bound: true);
const _offer = Offer(_ring, 480, seller: 'Outro');
final _now = DateTime(2026, 5, 4, 10);

void main() {
  test('comprar troca o ouro pelo item', () {
    final after = const Market(gold: 500, offers: [_offer]).buy(_offer);
    expect(after.gold, 20);
    expect(after.bag, [_ring]);
    expect(after.offers, isEmpty);
  });

  test('sem ouro, com a mochila cheia ou duas vezes, não compra', () {
    const poor = Market(gold: 479, offers: [_offer]);
    expect(poor.buy(_offer), same(poor));
    final full = Market(
      gold: 999,
      offers: const [_offer],
      bag: List.filled(Market.bagSize, _boots),
    );
    expect(full.buy(_offer), same(full));
    final once = const Market(gold: 999, offers: [_offer]).buy(_offer);
    expect(once.buy(_offer), same(once));
  });

  test('o mercador paga na hora e leva um só dos iguais', () {
    final after = const Market(
      gold: 0,
      bag: [_ring, _ring],
    ).sellToMerchant(_ring);
    expect(after.gold, 192);
    expect(after.bag, [_ring]);
  });

  test('item vinculado não sai da mochila', () {
    const market = Market(gold: 0, bag: [_boots]);
    expect(market.sellToMerchant(_boots), same(market));
    expect(market.announce(_boots, 40, _now), same(market));
  });

  test('anúncio fica dentro da faixa, vale 7 dias e tem taxa de 10%', () {
    const market = Market(gold: 0, bag: [_ring]);
    expect(market.announce(_ring, 239, _now), same(market));
    expect(market.announce(_ring, 961, _now), same(market));
    final after = market.announce(_ring, 500, _now);
    expect(after.bag, isEmpty);
    expect(after.gold, 0);
    final listing = after.listings.single;
    expect(listing.payout, 450);
    expect(listing.daysLeft(_now), 7);
    expect(listing.daysLeft(_now.add(const Duration(days: 6, hours: 1))), 1);
    expect(listing.daysLeft(_now.add(const Duration(days: 9))), 0);
  });

  test('cancelar devolve o item', () {
    final market = const Market(
      gold: 0,
      bag: [_ring],
    ).announce(_ring, 480, _now);
    final after = market.cancel(market.listings.single);
    expect(after.bag, [_ring]);
    expect(after.listings, isEmpty);
  });

  test('para toda raridade, o mercador paga menos que o menor anúncio', () {
    for (final rarity in Rarity.values) {
      expect(
        Market.merchantPrice(rarity),
        lessThan(Market.payoutOf(Market.minPrice(rarity))),
        reason: rarity.label,
      );
      final range = Market.maxPrice(rarity) - Market.minPrice(rarity);
      expect(range % Market.priceSteps, 0, reason: rarity.label);
    }
  });
}
