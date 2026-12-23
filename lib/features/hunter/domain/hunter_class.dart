import 'dart:math';

import 'package:flutter/painting.dart';

import '../../combat/domain/hunter_power.dart';
import '../../pose/domain/exercise.dart';

/// O que cada classe tem de melhor, de 0 a 1.
typedef Attributes = ({
  double strength,
  double agility,
  double endurance,
  double vitality,
  double focus,
});

/// Classe sorteada no despertar.
enum HunterClass {
  warrior(
    'Guerreiro',
    'Quem fica de pé quando todos recuam.',
    Exercise.pushUp,
    Color(0xFFFF6A1A),
    (strength: 0.8, agility: 0.6, endurance: 0.7, vitality: 0.7, focus: 0.55),
  ),
  monk(
    'Monge',
    'O golpe nasce no centro do corpo.',
    Exercise.sitUp,
    Color(0xFFFFD54A),
    (strength: 0.5, agility: 0.8, endurance: 0.75, vitality: 0.5, focus: 0.95),
  ),
  barbarian(
    'Bárbaro',
    'O chão treme antes do ataque.',
    Exercise.squat,
    Color(0xFFFF4B5C),
    (strength: 0.95, agility: 0.45, endurance: 0.6, vitality: 0.95, focus: 0.4),
  );

  const HunterClass(
    this.label,
    this.motto,
    this.specialty,
    this.color,
    this.attributes,
  );

  final String label;
  final String motto;
  final Exercise specialty;
  final Color color;
  final Attributes attributes;

  /// O bônus na luta, por extenso.
  String get bonus =>
      '+${(HunterPower.specialtyBonus * 100).round()}% de dano em '
      '${specialty.plural}';

  /// Novos sorteios depois do primeiro, sempre grátis: sorteio não se vende.
  static const freeRedraws = 1;

  /// Preço previsto para escolher a classe, sem sorteio. Com a loja ligada, o preço
  /// mostrado passa a ser o que ela informar.
  static const choicePrice = 'R\$ 9,99';

  /// Todas têm a mesma chance. A troca deixa de fora a classe atual.
  static HunterClass draw(Random random, {HunterClass? except}) {
    final options = [
      for (final c in values)
        if (c != except) c,
    ];
    return options[random.nextInt(options.length)];
  }
}
