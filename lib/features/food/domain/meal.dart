import 'food.dart';

/// Refeição registrada. Guarda os gramas já calculados, para um acerto na
/// tabela não mudar o passado.
class Meal {
  const Meal({required this.at, required this.label, required this.protein});

  factory Meal.of(DateTime at, Map<Food, double> portions, int extra) => Meal(
    at: at,
    label: [
      for (final food in portions.keys) food.label,
      if (extra > 0) 'Pelo rótulo',
    ].join(', '),
    protein: proteinOf(portions, extra),
  );

  static Meal? fromJson(Object? json) => switch (json) {
    {
      'at': final String at,
      'label': final String label,
      'protein': final int protein,
    }
        when protein > 0 =>
      switch (DateTime.tryParse(at)) {
        final time? => Meal(at: time, label: label, protein: protein),
        _ => null,
      },
    _ => null,
  };

  static int proteinOf(Map<Food, double> portions, int extra) =>
      (portions.entries.fold<double>(
                0,
                (sum, e) => sum + e.key.protein(e.value),
              ) +
              extra)
          .round();

  final DateTime at;
  final String label;

  /// Em gramas.
  final int protein;

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'label': label,
    'protein': protein,
  };
}
