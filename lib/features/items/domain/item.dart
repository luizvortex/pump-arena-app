import 'package:flutter/painting.dart';

enum ItemSlot {
  weapon('Arma'),
  gloves('Luvas'),
  ring('Anel'),
  helmet('Elmo'),
  armor('Peitoral'),
  boots('Botas');

  const ItemSlot(this.label);

  final String label;
}

/// Do mais comum ao mais raro. O bônus é de dano, em porcentagem.
enum Rarity {
  common('Comum', Color(0xFF8E97AA), 1),
  uncommon('Incomum', Color(0xFF6BE58E), 2),
  rare('Raro', Color(0xFF4C9BFF), 3),
  epic('Épico', Color(0xFFB87BFF), 5),
  legendary('Lendário', Color(0xFFFFD54A), 7),
  mythic('Mítico', Color(0xFFFF5A4E), 8);

  const Rarity(this.label, this.color, this.bonus);

  final String label;
  final Color color;
  final int bonus;
}

class Item {
  const Item(this.name, this.slot, this.rarity, {this.bound = false});

  final String name;
  final ItemSlot slot;
  final Rarity rarity;

  /// Veio de missão ou hábito: não pode ser vendido.
  final bool bound;
}
