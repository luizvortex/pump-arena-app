import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/save_data.dart';

/// O que este aparelho sabe da última cópia: de quem é e qual era.
typedef SyncMark = ({String user, int revision, String text, bool health});

/// Lê e devolve o progresso do aparelho por inteiro.
class LocalSave {
  static const _markKey = 'conta';

  final _prefs = SharedPreferencesAsync();

  Future<SaveData> read({required bool health}) async {
    final all = await _prefs.getAll();
    return SaveData({
      for (final MapEntry(:key, :value) in all.entries)
        if (SaveData.owns(key))
          key: ?switch (value) {
            final String text => text,
            final List<Object?> list => [...list.whereType<String>()],
            _ => null,
          },
    }, health: health);
  }

  /// Troca o progresso do aparelho por [data].
  Future<void> replace(SaveData data) async {
    // Grava antes de apagar: se o app fechar no meio, sobra e não falta.
    for (final MapEntry(:key, :value) in data.values.entries) {
      await switch (value) {
        final List<String> list => _prefs.setStringList(key, list),
        _ => _prefs.setString(key, '$value'),
      };
    }
    for (final key in await _prefs.getKeys()) {
      if (SaveData.owns(key) && !data.values.containsKey(key)) {
        await _prefs.remove(key);
      }
    }
  }

  Future<SyncMark?> mark(String user) async {
    try {
      final json = jsonDecode(await _prefs.getString(_markKey) ?? '');
      return switch (json) {
        {
          'user': final String saved,
          'revision': final int revision,
          'text': final String text,
          'health': final bool health,
        }
            when saved == user =>
          (user: user, revision: revision, text: text, health: health),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  Future<void> setMark(SyncMark mark) => _prefs.setString(
    _markKey,
    jsonEncode({
      'user': mark.user,
      'revision': mark.revision,
      'text': mark.text,
      'health': mark.health,
    }),
  );

  Future<void> clearMark() => _prefs.remove(_markKey);
}
