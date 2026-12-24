import 'package:flutter/material.dart';

import '../../features/items/domain/item.dart';
import '../../features/market/domain/market.dart';
import '../../features/ranked/domain/ranked.dart';
import '../theme/app_theme.dart';

/// Números de exemplo das telas que ainda não têm função. Cada parte sai
/// daqui quando a função de verdade entra; no fim, este arquivo some.
abstract final class Sample {
  static const equipped = <ItemSlot, Item>{
    ItemSlot.weapon: drop,
    ItemSlot.gloves: Item('Luvas gastas', ItemSlot.gloves, Rarity.common),
    ItemSlot.helmet: Item('Elmo do Batedor', ItemSlot.helmet, Rarity.uncommon),
    ItemSlot.armor: Item('Peitoral de couro', ItemSlot.armor, Rarity.common),
  };

  static const bag = [
    Item('Espada curta', ItemSlot.weapon, Rarity.uncommon),
    Item('Anel da Cripta', ItemSlot.ring, Rarity.rare),
    Item('Botas simples', ItemSlot.boots, Rarity.common, bound: true),
    Item('Elmo amassado', ItemSlot.helmet, Rarity.common),
    Item('Couraça do Chefe', ItemSlot.armor, Rarity.epic),
    Item('Luvas firmes', ItemSlot.gloves, Rarity.uncommon),
    Item('Faca velha', ItemSlot.weapon, Rarity.common),
  ];

  /// Mercado de teste, com ouro que não é o de verdade. As trocas valem até
  /// fechar o app.
  static const market = Market(
    gold: 1000,
    bag: bag,
    offers: [
      Offer(
        Item('Espada do Rei', ItemSlot.weapon, Rarity.legendary),
        4200,
        seller: 'Dandara',
      ),
      Offer(
        Item('Peitoral de osso', ItemSlot.armor, Rarity.epic),
        1500,
        seller: 'Ícaro',
      ),
      Offer(
        Item('Anel de gelo', ItemSlot.ring, Rarity.rare),
        480,
        seller: 'Bento',
      ),
      Offer(
        Item('Botas de trilha', ItemSlot.boots, Rarity.uncommon),
        110,
        seller: 'Yara',
      ),
      Offer(
        Item('Elmo de ferro', ItemSlot.helmet, Rarity.uncommon),
        135,
        seller: 'Tomé',
      ),
      Offer(
        Item('Luvas gastas', ItemSlot.gloves, Rarity.common),
        30,
        seller: 'Yara',
      ),
    ],
  );

  /// O que o mercador reveza nas ofertas do dia.
  static const _deals = [
    Offer(drop, 480, seller: _merchant),
    Offer(
      Item('Anel da Cripta', ItemSlot.ring, Rarity.epic),
      900,
      seller: _merchant,
    ),
    Offer(
      Item('Elmo do Batedor', ItemSlot.helmet, Rarity.uncommon),
      90,
      seller: _merchant,
    ),
    Offer(
      Item('Couraça do Chefe', ItemSlot.armor, Rarity.epic),
      1200,
      seller: _merchant,
    ),
    Offer(
      Item('Luvas de osso', ItemSlot.gloves, Rarity.rare),
      360,
      seller: _merchant,
    ),
    Offer(
      Item('Botas de gelo', ItemSlot.boots, Rarity.rare),
      400,
      seller: _merchant,
    ),
  ];
  static const _merchant = 'Mercador';

  /// O mercado de teste no dia de [now], mantendo o que já foi negociado.
  static Market marketOn(DateTime now, [Market current = market]) =>
      current.onDay(now, _deals);

  /// Ranqueada de exemplo, até existir servidor.
  static const ranked = Ranked(shields: 655, duelsToday: 2, daysThisWeek: 3);

  static const drop = Item('Lâmina do Goblin', ItemSlot.weapon, Rarity.rare);
}

/// Avisa que os números da tela ainda são de exemplo.
class SampleNotice extends StatelessWidget {
  const SampleNotice({super.key, this.text = 'Modelo com números de exemplo'});

  final String text;

  /// Resposta a um toque em algo que ainda não funciona.
  static void tell(BuildContext context) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Ainda é um modelo: esta parte vem depois.'),
      ),
    );

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(Icons.edit_outlined, size: 14, color: AppColors.muted),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
        ),
      ),
    ],
  );
}
