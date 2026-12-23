/// Ajuda dos atributos na luta. É pequena de propósito: o que vence é a
/// repetição.
class HunterPower {
  const HunterPower({
    this.damageBonus = 0,
    this.critBonus = 0,
    this.comboBonus = Duration.zero,
  });

  /// Fração somada ao dano: 0,05 é +5%.
  final double damageBonus;

  /// Somado à chance de crítico.
  final double critBonus;

  /// Tempo a mais parado antes de perder o combo.
  final Duration comboBonus;
}
