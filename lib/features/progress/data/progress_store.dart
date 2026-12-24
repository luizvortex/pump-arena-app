import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../hunter/data/hunter_store.dart';
import '../../missions/domain/day_log.dart';
import '../../missions/domain/routine.dart';
import '../../rank/domain/rank.dart';
import '../domain/attribute.dart';
import '../domain/change.dart';
import '../domain/progress.dart';
import '../domain/workout.dart';

/// Guarda treinos, dias, rotina e pontos no aparelho. A conta copia daqui.
class ProgressStore {
  static const _workoutsKey = 'treinos';
  static const _spentKey = 'pontos';
  static const _daysKey = 'dias';
  static const _routineKey = 'rotina';
  static const _rankKey = 'rank';

  /// Ficam fora da cópia da conta: o valor certo está no servidor.
  static const _towerGoldKey = 'ouro-torre';
  static const _clanGoldKey = 'ouro-cla';

  /// Muda a cada gravação, para outras telas se atualizarem.
  static final saves = ValueNotifier(0);

  final _prefs = SharedPreferencesAsync();
  Future<void> _pending = Future.value();

  Future<Progress> load() async {
    final saved = await _prefs.getStringList(_workoutsKey) ?? const [];
    final spent = await _readMap(_spentKey);
    final days = await _readMap(_daysKey);
    final rank = await _prefs.getString(_rankKey);
    return Progress(
      workouts: [for (final line in saved) ?Workout.fromJson(_decode(line))],
      spent: {
        for (final a in Attribute.values)
          if (spent[a.name] case final int n when n > 0) a: n,
      },
      days: {
        for (final MapEntry(:key, :value) in days.entries)
          if ((DateTime.tryParse(key), value) case (
            final day?,
            final Map<String, Object?> json,
          ))
            Workout.dayOf(day): DayLog.fromJson(json),
      },
      routine: Routine.fromJson(await _readMap(_routineKey)),
      seenRank: Rank.values.where((r) => r.name == rank).firstOrNull,
      towerGold: await _prefs.getInt(_towerGoldKey) ?? 0,
      clanGold: await _prefs.getInt(_clanGoldKey) ?? 0,
    );
  }

  Future<Map<String, Object?>> _readMap(String key) async =>
      switch (_decode(await _prefs.getString(key) ?? '')) {
        final Map<String, Object?> map => map,
        _ => const {},
      };

  static Object? _decode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  Future<void> _saveDays(Progress progress) => _prefs.setString(
    _daysKey,
    jsonEncode({
      for (final MapEntry(:key, :value) in progress.days.entries)
        key.toIso8601String().substring(0, 10): value.toJson(),
    }),
  );

  /// Guarda o treino e diz o que ele rendeu. Chamar de novo com o mesmo
  /// início atualiza o que estava guardado.
  Future<Gain> record(Workout workout) => _enqueue(() async {
    final saved = await load();
    final hunter = await HunterStore().load();
    final before = saved.without(workout, hunter);
    final after = before.add(workout).checkWorkout(hunter, workout.startedAt);
    await _prefs.setStringList(_workoutsKey, [
      for (final w in after.workouts) jsonEncode(w.toJson()),
    ]);
    await _saveDays(after);
    saves.value++;
    return Gain(
      before: before,
      after: after,
      workout: after.workouts.firstWhere(workout.isSame),
    );
  });

  /// Marca ou desmarca algo no dia de [now].
  Future<Change> log(DateTime now, DayLog Function(DayLog day) update) =>
      _enqueue(() async {
        final before = await load();
        final after = before.withDay(now, update(before.day(now)));
        await _saveDays(after);
        saves.value++;
        return Change(before: before, after: after, at: now);
      });

  Future<void> saveRoutine(Routine routine) => _enqueue(() async {
    await _prefs.setString(_routineKey, jsonEncode(routine.toJson()));
    saves.value++;
  });

  /// O rank já foi mostrado: não mostra de novo.
  Future<void> sawRank(Rank rank) => _enqueue(() async {
    await _prefs.setString(_rankKey, rank.name);
    saves.value++;
  });

  /// O total que a torre ranqueada já deu, sempre o do servidor.
  Future<void> setTowerGold(int gold) => _setGold(_towerGoldKey, gold);

  /// O total que os clãs já deram, sempre o do servidor.
  Future<void> setClanGold(int gold) => _setGold(_clanGoldKey, gold);

  Future<void> _setGold(String key, int gold) => _enqueue(() async {
    if ((await _prefs.getInt(key) ?? 0) == gold) return;
    await _prefs.setInt(key, gold);
    saves.value++;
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
