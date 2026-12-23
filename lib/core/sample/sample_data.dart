import 'package:flutter/material.dart';

import '../../features/items/domain/item.dart';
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
    Item('Botas simples', ItemSlot.boots, Rarity.common),
    Item('Elmo amassado', ItemSlot.helmet, Rarity.common),
    Item('Couraça do Chefe', ItemSlot.armor, Rarity.epic),
    Item('Luvas firmes', ItemSlot.gloves, Rarity.uncommon),
    Item('Faca velha', ItemSlot.weapon, Rarity.common),
  ];
  static const bagSize = 30;

  /// Itens à venda e o preço em ouro.
  static const offers = [
    (Item('Espada do Rei', ItemSlot.weapon, Rarity.legendary), 4200),
    (Item('Peitoral de osso', ItemSlot.armor, Rarity.epic), 1500),
    (Item('Anel de gelo', ItemSlot.ring, Rarity.rare), 480),
    (Item('Botas de trilha', ItemSlot.boots, Rarity.uncommon), 120),
    (Item('Luvas gastas', ItemSlot.gloves, Rarity.common), 30),
  ];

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
