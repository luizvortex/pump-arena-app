import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/attribute.dart';
import '../domain/progress.dart';
import '../domain/workout.dart';

/// Guarda os treinos e os pontos distribuídos no aparelho, até existir conta.
class ProgressStore {
  static const _workoutsKey = 'treinos';
  static const _spentKey = 'pontos';

  /// Muda a cada gravação, para outras telas se atualizarem.
  static final saves = ValueNotifier(0);

  final _prefs = SharedPreferencesAsync();
  Future<void> _pending = Future.value();

  Future<Progress> load() async {
    final saved = await _prefs.getStringList(_workoutsKey) ?? const [];
    final spent = _decode(await _prefs.getString(_spentKey) ?? '{}');
    return Progress(
      workouts: [for (final line in saved) ?Workout.fromJson(_decode(line))],
      spent: {
        if (spent is Map<String, Object?>)
          for (final a in Attribute.values)
            if (spent[a.name] case final int n when n > 0) a: n,
      },
    );
  }

  static Object? _decode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  /// Guarda o treino e diz o que ele rendeu. Chamar de novo com o mesmo
  /// início atualiza o que estava guardado.
  Future<Gain> record(Workout workout) => _enqueue(() async {
    final saved = await load();
    final after = saved.add(workout);
    await _prefs.setStringList(_workoutsKey, [
      for (final w in after.workouts) jsonEncode(w.toJson()),
    ]);
    saves.value++;
    return Gain(
      before: Progress(
        workouts: [
          for (final w in saved.workouts)
            if (!w.isSame(workout)) w,
        ],
        spent: saved.spent,
      ),
      after: after,
      workout: after.workouts.firstWhere(workout.isSame),
    );
  });

  Future<void> spend(Map<Attribute, int> choice) => _enqueue(() async {
    final after = (await load()).spend(choice);
    await _prefs.setString(
      _spentKey,
      jsonEncode({
        for (final MapEntry(:key, :value) in after.spent.entries)
          key.name: value,
      }),
    );
    saves.value++;
  });

  /// Uma gravação por vez, para nenhuma apagar a outra.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
