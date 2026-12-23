import 'dart:math';

import 'hunter.dart';

/// Contas do resumo: referência de peso e projeções. São estimativas
/// conservadoras, não recomendação médica.
class BodyPlan {
  const BodyPlan(this.hunter);

  /// Faixa de referência da OMS para adultos.
  static const minBmi = 18.5;
  static const maxBmi = 25.0;

  /// Mudança de peso por semana, em parte do peso atual.
  static const _lossPerWeek = 0.005;
  static const _gainPerWeek = 0.0025;

  static const weeks = 13;

  /// Teto de aumento de volume por semana.
  static const maxWeeklyGrowth = 0.1;

  final Hunter hunter;

  static double bmiOf(num weightKg, int heightCm) =>
      weightKg / pow(heightCm / 100, 2);

  double get bmi => bmiOf(hunter.weightKg, hunter.heightCm);

  /// Pesos que a meta pode ter; nulo quando ela não se aplica.
  ///
  /// Perder peso nunca leva abaixo da faixa de referência nem passa de 15%.
  static ({int min, int max})? targetRange(
    Goal goal,
    int weightKg,
    int heightCm,
  ) {
    switch (goal) {
      case Goal.loseWeight:
        final healthy = (minBmi * pow(heightCm / 100, 2)).ceil();
        final low = max(healthy, (weightKg * 0.85).ceil());
        return low < weightKg ? (min: low, max: weightKg - 1) : null;
      case Goal.gainWeight:
        return (min: weightKg + 1, max: weightKg + 10);
      case Goal.strength || Goal.routine:
        return null;
    }
  }

  /// Peso estimado, um valor por semana; nulo sem meta de peso.
  List<double>? get weightCurve {
    final target = hunter.targetWeightKg;
    if (target == null || !hunter.goal.changesWeight) return null;
    final rate = target < hunter.weightKg ? -_lossPerWeek : _gainPerWeek;
    final curve = [hunter.weightKg.toDouble()];
    while (curve.last != target) {
      final next = curve.last * (1 + rate);
      curve.add(rate < 0 ? max(next, target * 1.0) : min(next, target * 1.0));
    }
    return curve;
  }

  /// Repetições por treino ao longo de 90 dias, um valor por semana.
  List<double> get repsCurve {
    final start = switch (hunter.experience) {
      Experience.beginner => 20,
      Experience.returning => 35,
      Experience.regular => 60,
    };
    final growth = min(maxWeeklyGrowth, 0.02 + 0.01 * hunter.daysPerWeek);
    return [
      for (var week = 0; week <= weeks; week++)
        start * pow(1 + growth, week).toDouble(),
    ];
  }
}
