import 'package:flutter/material.dart';

import '../../features/hunter/domain/hunter_class.dart';
import '../../features/items/domain/item.dart';
import '../../features/missions/domain/mission.dart';
import '../theme/app_theme.dart';

/// Números de exemplo das telas que ainda não têm função. Cada parte sai
/// daqui quando a função de verdade entra; no fim, este arquivo some.
abstract final class Sample {
  static const level = 3;
  static const xp = 124;
  static const levelXp = 200;
  static const gold = 240;

  /// Treinos da semana, de segunda a domingo; hoje é [today].
  static const trained = [true, true, true, false, false, false, false];
  static const today = 3;
  static const streak = 3;

  static Mission workout(HunterClass hunterClass) => Mission(
    icon: Icons.fitness_center,
    title: '20 ${hunterClass.specialty.plural}',
    done: 12,
    goal: 20,
    xp: 40,
    color: AppColors.fire,
  );

  static const routine = [
    Mission(
      icon: Icons.water_drop_outlined,
      title: 'Beber água',
      done: 5,
      goal: 8,
      unit: 'copos',
      xp: 10,
      countable: true,
    ),
    Mission(
      icon: Icons.restaurant,
      title: 'Comer proteína',
      done: 3,
      goal: 3,
      unit: 'refeições',
      xp: 10,
    ),
    Mission(
      icon: Icons.bedtime_outlined,
      title: 'Dormir no horário',
      done: 0,
      goal: 1,
      note: 'Hoje às 22:30',
      xp: 20,
    ),
  ];

  static const personal = [
    Mission(
      icon: Icons.menu_book,
      title: 'Estudar 30 minutos',
      done: 0,
      goal: 1,
      xp: 10,
    ),
  ];

  static const week = [
    Mission(
      icon: Icons.stairs_outlined,
      title: 'Vencer 3 andares',
      done: 2,
      goal: 3,
      xp: 150,
      color: AppColors.fire,
    ),
    Mission(
      icon: Icons.bedtime_outlined,
      title: '5 noites no horário',
      done: 3,
      goal: 5,
      xp: 150,
    ),
  ];

  static const attributes = [
    ('Força', 14),
    ('Agilidade', 9),
    ('Resistência', 11),
    ('Vitalidade', 10),
    ('Foco', 8),
  ];
  static const maxAttribute = 25;

  static const totals = [
    ('412', 'repetições'),
    ('9', 'treinos'),
    ('38', 'recorde'),
  ];
  static const lastWorkouts = [15, 18, 17, 24, 27, 30, 38];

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

  static const rewardXp = 85;
  static const rewardLeft = 24;
  static const rewardGold = 30;
  static const drop = Item('Lâmina do Goblin', ItemSlot.weapon, Rarity.rare);
}

/// Avisa que os números da tela ainda são de exemplo.
class SampleNotice extends StatelessWidget {
  const SampleNotice({super.key});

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
          'Modelo com números de exemplo',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
        ),
      ),
    ],
  );
}
