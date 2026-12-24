import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/hunter.dart';
import '../domain/hunter_class.dart';

/// Classe sorteada e quantas vezes ela já foi trocada.
typedef ClassDrawn = ({HunterClass hunterClass, int redraws});

/// Guarda o registro no aparelho. A conta copia daqui.
class HunterStore {
  static const _key = 'cacador-2';
  static const _classKey = 'classe';

  final _prefs = SharedPreferencesAsync();

  /// Nulo para quem ainda não passou pela apresentação.
  Future<Hunter?> load() async {
    final saved = await _prefs.getString(_key);
    if (saved == null) return null;
    final json = jsonDecode(saved) as Map<String, Object?>;
    // Vale a última classe sorteada, mesmo se o app fechou logo depois.
    final drawn = await _readDraw();
    if (drawn != null) json['class'] = drawn.hunterClass.name;
    return Hunter.fromJson(json);
  }

  Future<void> save(Hunter hunter) =>
      _prefs.setString(_key, jsonEncode(hunter.toJson()));

  /// Primeiro sorteio. Depois dele, devolve sempre o que está guardado:
  /// fechar o app no meio não dá nova chance.
  Future<ClassDrawn> drawClass(Random random) async {
    final saved = await _readDraw();
    if (saved != null) return saved;
    return _writeDraw((hunterClass: HunterClass.draw(random), redraws: 0));
  }

  /// Troca grátis por uma classe diferente. Nulo quando ela já foi usada.
  Future<ClassDrawn?> redrawForFree(Random random) async {
    final saved = await _readDraw();
    if (saved == null || saved.redraws >= HunterClass.freeRedraws) return null;
    return _writeDraw((
      hunterClass: HunterClass.draw(random, except: saved.hunterClass),
      redraws: saved.redraws + 1,
    ));
  }

  Future<ClassDrawn?> _readDraw() async {
    final parts = (await _prefs.getString(_classKey))?.split(':');
    if (parts == null) return null;
    for (final c in HunterClass.values) {
      if (c.name != parts.first) continue;
      final redraws = parts.length > 1 ? int.tryParse(parts[1]) : null;
      return (hunterClass: c, redraws: redraws ?? 0);
    }
    return null;
  }

  /// Classe e trocas vão juntas, para nunca ficar só metade guardada.
  Future<ClassDrawn> _writeDraw(ClassDrawn drawn) async {
    await _prefs.setString(
      _classKey,
      '${drawn.hunterClass.name}:${drawn.redraws}',
    );
    return drawn;
  }
}
