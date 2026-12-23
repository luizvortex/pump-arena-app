import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/dungeon.dart';
import '../domain/dungeon_progress.dart';

/// Guarda o progresso no aparelho.
class DungeonProgressStore {
  /// [scope] separa a demonstração do progresso de verdade.
  DungeonProgressStore({this.scope = 'progresso'});

  /// Muda a cada gravação, para outras telas se atualizarem.
  static final saves = ValueNotifier(0);

  final String scope;
  final _prefs = SharedPreferencesAsync();

  String _key(Dungeon dungeon) => '$scope.${dungeon.id}';

  /// Formato: andares vencidos e, depois, derrotados em cada andar.
  Future<DungeonProgress> load(Dungeon dungeon) async {
    final saved = await _prefs.getStringList(_key(dungeon));
    if (saved == null || saved.isEmpty) return const DungeonProgress();
    final values = [for (final v in saved) int.tryParse(v) ?? 0];
    final floors = dungeon.floors;
    return DungeonProgress(
      cleared: values.first.clamp(0, floors.length),
      defeated: {
        for (var i = 0; i < floors.length && i + 1 < values.length; i++)
          i: values[i + 1].clamp(0, floors[i].enemies.length - 1),
      },
    );
  }

  Future<void> save(Dungeon dungeon, DungeonProgress progress) async {
    await _prefs.setStringList(_key(dungeon), [
      '${progress.cleared}',
      for (var i = 0; i < dungeon.floors.length; i++)
        '${progress.defeatedIn(i)}',
    ]);
    saves.value++;
  }
}
