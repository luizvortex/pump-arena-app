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

  /// Textos de dias que não deram para ler, só neste aparelho.
  static const _brokenDaysKey = 'dias-ilegiveis';
  static const _routineKey = 'rotina';
  static const _rankKey = 'rank';

  /// Ficam fora da cópia da conta: o valor certo está no servidor.
  static const _towerGoldKey = 'ouro-torre';
  static const _clanGoldKey = 'ouro-cla';

  /// Muda a cada gravação, para outras telas se atualizarem.
  static final saves = ValueNotifier(0);

  final _prefs = SharedPreferencesAsync();

  /// A última gravação em andamento, de qualquer tela; nulo se não há.
  static Future<void>? _pending;

  /// Solta a fila: o que um teste deixou pela metade não termina mais.
  @visibleForTesting
  static void reset() => _pending = null;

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

  Future<void> _saveDays(Progress progress) async {
    final old = await _prefs.getString(_daysKey) ?? '';
    if (old.isNotEmpty && _decode(old) is! Map<String, Object?>) {
      await _prefs.setStringList(_brokenDaysKey, [
        ...?await _prefs.getStringList(_brokenDaysKey),
        old,
      ]);
    }
    await _prefs.setString(
      _daysKey,
      jsonEncode({
        for (final MapEntry(:key, :value) in progress.days.entries)
          Workout.dateLabel(key): value.toJson(),
      }),
    );
  }

  /// Guarda o treino e diz o que ele rendeu. Chamar de novo com o mesmo
  /// início atualiza o que estava guardado.
  Future<Gain> record(Workout workout) => alone(() async {
    final saved = await load();
    final hunter = await HunterStore().load();
    final before = saved.without(workout, hunter);
    final after = before.add(workout).checkWorkout(hunter, workout.day);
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
      alone(() async {
        final before = await load();
        final after = before.withDay(now, update(before.day(now)));
        await _saveDays(after);
        saves.value++;
        return Change(before: before, after: after, at: now);
      });

  Future<void> saveRoutine(Routine routine) => alone(() async {
    await _prefs.setString(_routineKey, jsonEncode(routine.toJson()));
    saves.value++;
  });

  /// Muda a rotina que está guardada, e não a que a tela mostrava. Uma meta
  /// menor pode cumprir a missão do dia de [now].
  Future<void> changeRoutine(
    DateTime now,
    Routine Function(Routine routine) update,
  ) => alone(() async {
    final saved = await load();
    final after = saved.withRoutine(update(saved.routine));
    await _prefs.setString(_routineKey, jsonEncode(after.routine.toJson()));
    final checked = after.checkDay(await HunterStore().load(), now);
    if (!identical(checked, after)) await _saveDays(checked);
    saves.value++;
  });

  /// O registro mudou, e as metas de [now] com ele.
  Future<void> checkDay(DateTime now) => alone(() async {
    final saved = await load();
    final checked = saved.checkDay(await HunterStore().load(), now);
    if (identical(checked, saved)) return;
    await _saveDays(checked);
    saves.value++;
  });

  /// O rank já foi mostrado: não mostra de novo.
  Future<void> sawRank(Rank rank) => alone(() async {
    await _prefs.setString(_rankKey, rank.name);
    saves.value++;
  });

  /// O total que a torre ranqueada já deu, sempre o do servidor.
  Future<void> setTowerGold(int gold) => _setGold(_towerGoldKey, gold);

  /// O total que os clãs já deram, sempre o do servidor.
  Future<void> setClanGold(int gold) => _setGold(_clanGoldKey, gold);

  Future<void> _setGold(String key, int gold) => alone(() async {
    if ((await _prefs.getInt(key) ?? 0) == gold) return;
    await _prefs.setInt(key, gold);
    saves.value++;
  });

  Future<void> spend(Map<Attribute, int> choice) => alone(() async {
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

  /// Uma gravação por vez, para nenhuma apagar a outra. A cópia da conta
  /// também entra na fila.
  static Future<T> alone<T>(Future<T> Function() action) {
    final previous = _pending;
    final result = previous == null ? action() : previous.then((_) => action());
    late final Future<void> mine;
    void done() {
      if (identical(_pending, mine)) _pending = null;
    }

    mine = result.then<void>((_) => done(), onError: (_) => done());
    _pending = mine;
    return result;
  }
}
