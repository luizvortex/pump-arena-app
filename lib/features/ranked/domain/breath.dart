/// Quantos duelos seguidos ainda dá para fazer, somando todos os modos. Cada
/// duelo gasta um, e volta um a cada [recharge]. O treino não gasta.
///
/// Os valores precisam ser os mesmos do servidor (ranqueada_modos).
class Breath {
  const Breath([this.fullAt]);

  static const max = 5;
  static const recharge = Duration(minutes: 15);

  /// Quando estará cheio, no relógio deste aparelho; nulo se já está.
  final DateTime? fullAt;

  Duration _missing(DateTime now) {
    final missing = fullAt?.difference(now) ?? Duration.zero;
    return missing.isNegative ? Duration.zero : missing;
  }

  int left(DateTime now) =>
      (max - _missing(now).inMilliseconds / recharge.inMilliseconds)
          .floor()
          .clamp(0, max);

  /// Quanto falta para voltar mais um; nulo com o fôlego cheio.
  Duration? next(DateTime now) {
    final left = this.left(now);
    return left == max ? null : _missing(now) - recharge * (max - left - 1);
  }
}
