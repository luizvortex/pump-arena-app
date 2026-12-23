import 'dart:math';

import '../../pose/domain/exercise.dart';

/// Um treino guardado.
class Workout {
  const Workout({
    required this.startedAt,
    required this.reps,
    this.cleared = false,
    this.floorCredited = false,
    this.credited = const {},
    this.xp = 0,
    this.portal,
  });

  /// Nulo se o que está guardado não dá para ler.
  static Workout? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final at = json['at'];
    if (at is! int) return null;
    return Workout(
      startedAt: DateTime.fromMillisecondsSinceEpoch(at),
      reps: _counts(json['reps']),
      credited: _counts(json['credited']),
      cleared: json['cleared'] == true,
      floorCredited: json['floor'] == true,
      portal: switch (json['portal']) {
        final int at => DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
        _ => null,
      },
      xp: switch (json['xp']) {
        final int xp => max(0, xp),
        _ => 0,
      },
    );
  }

  static Map<Exercise, int> _counts(Object? json) => {
    if (json is Map<String, Object?>)
      for (final e in Exercise.values)
        if (json[e.name] case final int n when n > 0) e: n,
  };

  /// Também identifica o treino: guardar de novo substitui o anterior.
  final DateTime startedAt;
  final Map<Exercise, int> reps;

  /// O andar foi vencido neste treino.
  final bool cleared;

  /// O andar vencido ainda estava no limite do dia e rendeu prêmio.
  final bool floorCredited;

  /// Repetições que renderam XP e atributo; veja [Progress.dailyReps].
  final Map<Exercise, int> credited;
  final int xp;

  /// Dia do portal do dia enfrentado; nulo nos outros treinos.
  final DateTime? portal;

  /// O aparelho guarda só até os milissegundos.
  bool isSame(Workout other) =>
      startedAt.millisecondsSinceEpoch ==
      other.startedAt.millisecondsSinceEpoch;

  int get total => reps.values.fold(0, (a, b) => a + b);
  int get totalCredited => credited.values.fold(0, (a, b) => a + b);

  /// Dia do treino, sem hora. Em UTC para a conta de dias não sofrer com
  /// horário de verão.
  DateTime get day => dayOf(startedAt);

  static DateTime dayOf(DateTime at) => DateTime.utc(at.year, at.month, at.day);

  Map<String, Object?> toJson() => {
    'at': startedAt.millisecondsSinceEpoch,
    'reps': {
      for (final MapEntry(:key, :value) in reps.entries) key.name: value,
    },
    'credited': {
      for (final MapEntry(:key, :value) in credited.entries) key.name: value,
    },
    'cleared': cleared,
    'floor': floorCredited,
    'xp': xp,
    'portal': ?portal?.millisecondsSinceEpoch,
  };
}
