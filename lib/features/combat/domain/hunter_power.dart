import '../../pose/domain/exercise.dart';

/// Ajuda dos atributos e da classe na luta. É pequena de propósito: o que vence é a
/// repetição.
class HunterPower {
  const HunterPower({
    this.damageBonus = 0,
    this.critBonus = 0,
    this.comboBonus = Duration.zero,
    this.defense = 0,
    this.healthBonus = 0,
    this.specialty,
  });

  /// Dano a mais no exercício da classe, igual para todas.
  static const specialtyBonus = 0.05;

  /// Fração somada ao dano: 0,05 é +5%.
  final double damageBonus;

  /// Somado à chance de crítico.
  final double critBonus;

  /// Tempo a mais parado antes de perder o combo e ser atacado.
  final Duration comboBonus;

  /// Fração tirada do dano recebido: 0,05 é 5% a menos.
  final double defense;

  /// Somado à vida máxima.
  final double healthBonus;

  /// O exercício da classe; nulo sem classe.
  final Exercise? specialty;

  /// Tudo o que se soma ao dano em [exercise].
  double damageBonusIn(Exercise exercise) =>
      damageBonus + (exercise == specialty ? specialtyBonus : 0);
}
