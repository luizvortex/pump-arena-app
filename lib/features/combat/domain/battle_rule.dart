import 'combat_engine.dart';

/// Regra diferente que vale em uma luta inteira.
enum BattleRule {
  depth(
    'Só golpe fundo',
    'Repetição com menos de 60% de amplitude não causa dano.',
    minAmplitude: 0.6,
  ),
  hurry(
    'Sem trégua',
    'Os inimigos atacam a cada 4 segundos parado, em vez de 5.',
    window: Duration(seconds: 4),
  ),
  critical(
    'Crítico triplo',
    'Golpe crítico causa o triplo do dano, em vez do dobro.',
    critMultiplier: 3,
  ),
  horde('Horda', 'Eles vêm em trios: são mais inimigos, com metade da vida.');

  const BattleRule(
    this.title,
    this.description, {
    this.minAmplitude = 0,
    this.window = CombatEngine.comboWindow,
    this.critMultiplier = CombatEngine.critMultiplier,
  });

  final String title;
  final String description;

  /// Abaixo disso a repetição mantém o ritmo, mas não causa dano.
  final double minAmplitude;

  /// Tempo parado até o golpe do inimigo.
  final Duration window;
  final double critMultiplier;
}
