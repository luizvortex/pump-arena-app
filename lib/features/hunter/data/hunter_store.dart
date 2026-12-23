import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/hunter.dart';
import '../domain/hunter_class.dart';

/// Guarda o registro no aparelho, até existir conta.
class HunterStore {
  static const _key = 'cacador-2';
  static const _classKey = 'classe';

  final _prefs = SharedPreferencesAsync();

  /// Nulo para quem ainda não passou pela apresentação.
  Future<Hunter?> load() async {
    final saved = await _prefs.getString(_key);
    if (saved == null) return null;
    return Hunter.fromJson(jsonDecode(saved) as Map<String, Object?>);
  }

  Future<void> save(Hunter hunter) =>
      _prefs.setString(_key, jsonEncode(hunter.toJson()));

  /// O destino sai uma vez só: fechar o app no meio não dá nova chance.
  Future<HunterClass> drawClass(Random random) async {
    final saved = await _prefs.getString(_classKey);
    for (final c in HunterClass.values) {
      if (c.name == saved) return c;
    }
    final drawn = HunterClass.draw(random);
    await _prefs.setString(_classKey, drawn.name);
    return drawn;
  }
}
