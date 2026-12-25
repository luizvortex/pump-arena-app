import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../progress/data/progress_store.dart';
import '../domain/save_data.dart';

/// O que este aparelho sabe da última cópia: de quem é e qual era.
/// [health] diz se a cópia levou os dados de saúde.
typedef SyncMark = ({String user, int revision, String text, bool health});

/// Lê e devolve o progresso do aparelho por inteiro.
class LocalSave {
  static const _markKey = 'conta';
  static const _sentKey = 'conta-envio';
  static const _choiceKey = 'conta-saude';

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
  /// Na fila das gravações: um treino guardado agora entra depois, sobre a cópia.
  Future<void> replace(SaveData data) => ProgressStore.alone(() async {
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
  });

  /// O que está em [key], se for de [user].
  Future<Map<String, Object?>?> _of(String user, String key) async {
    try {
      return switch (jsonDecode(await _prefs.getString(key) ?? '')) {
        final Map<String, Object?> json when json['user'] == user => json,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  Future<SyncMark?> mark(String user) async {
    final json = await _of(user, _markKey);
    if (json case {
      'revision': final int revision,
      'text': final String text,
      'health': final bool health,
    }) {
      // Versões anteriores guardavam o texto em outra ordem.
      final data = SaveData.parse(text);
      return (
        user: user,
        revision: revision,
        text: data?.text ?? text,
        health: data?.health ?? health,
      );
    }
    return null;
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

  Future<void> clearMark() async {
    await _prefs.remove(_markKey);
    await _prefs.remove(_sentKey);
  }

  /// O último envio sem resposta: pode ou não ter chegado à conta.
  Future<String?> sent(String user) async =>
      switch (await _of(user, _sentKey)) {
        {'text': final String text} => text,
        _ => null,
      };

  Future<void> setSent(String user, String text) =>
      _prefs.setString(_sentKey, jsonEncode({'user': user, 'text': text}));

  Future<void> clearSent() => _prefs.remove(_sentKey);

  /// Guardar ou não a saúde, se a conta ainda não atendeu à escolha.
  Future<bool?> choice(String user) async {
    if (await _of(user, _choiceKey) case {'health': final bool on}) return on;
    // Versões anteriores anotavam a escolha na marca, à frente da cópia.
    if (await _of(user, _markKey) case {
      'health': final bool on,
      'text': final String text,
    } when SaveData.parse(text)?.health == !on) {
      return on;
    }
    return null;
  }

  Future<void> setChoice(String user, {required bool health}) => _prefs
      .setString(_choiceKey, jsonEncode({'user': user, 'health': health}));

  Future<void> clearChoice() => _prefs.remove(_choiceKey);
}
