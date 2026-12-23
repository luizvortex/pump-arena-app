import 'package:shared_preferences/shared_preferences.dart';

import '../domain/daily_portal.dart';
import 'dungeon_progress_store.dart';

/// Guarda quantos inimigos do portal de hoje já caíram. O de ontem é
/// esquecido.
class DailyPortalStore {
  DailyPortalStore({this.scope = 'progresso'});

  /// Separa a demonstração do progresso de verdade.
  final String scope;
  final _prefs = SharedPreferencesAsync();

  String get _key => '$scope.portal-do-dia';

  Future<int> load(DailyPortal portal) async =>
      switch (await _prefs.getStringList(_key)) {
        [final day, final count] when day == portal.day.toIso8601String() =>
          (int.tryParse(count) ?? 0).clamp(0, portal.enemies),
        _ => 0,
      };

  Future<void> save(DailyPortal portal, int defeated) async {
    await _prefs.setStringList(_key, [
      portal.day.toIso8601String(),
      '$defeated',
    ]);
    DungeonProgressStore.saves.value++;
  }
}
