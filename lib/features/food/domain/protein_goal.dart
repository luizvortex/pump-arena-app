import 'dart:math';

import '../../hunter/domain/hunter.dart';

/// Meta diária de proteína, em gramas.
abstract final class ProteinGoal {
  static const min = 40;
  static const max = 220;
  static const step = 5;

  /// Começo da faixa indicada para quem treina (1,4 a 2 g por kg).
  static const _perKg = 1.4;

  /// Acima deste IMC o peso a mais não pede mais proteína.
  static const _maxBmi = 25;

  static int suggested(Hunter hunter) {
    final meters = hunter.heightCm / 100;
    final weight = [
      hunter.weightKg.toDouble(),
      _maxBmi * pow(meters, 2).toDouble(),
    ].reduce((a, b) => a < b ? a : b);
    return clamp((weight * _perKg / step).round() * step);
  }

  static int clamp(int grams) => grams.clamp(min, max);
}
