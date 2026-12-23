import 'package:shared_preferences/shared_preferences.dart';

import '../domain/hunter.dart';

/// Guarda o registro no aparelho, até existir conta.
class HunterStore {
  static const _key = 'cacador';

  final _prefs = SharedPreferencesAsync();

  /// Nulo para quem ainda não passou pela apresentação.
  Future<Hunter?> load() async {
    final saved = await _prefs.getStringList(_key);
    if (saved == null || saved.length < 3 || saved[0].isEmpty) return null;
    return Hunter(
      name: saved[0],
      experience: Experience.values.firstWhere(
        (e) => e.name == saved[1],
        orElse: () => Experience.beginner,
      ),
      daysPerWeek: (int.tryParse(saved[2]) ?? 3).clamp(
        Hunter.minDays,
        Hunter.maxDays,
      ),
    );
  }

  Future<void> save(Hunter hunter) => _prefs.setStringList(_key, [
    hunter.name,
    hunter.experience.name,
    '${hunter.daysPerWeek}',
  ]);
}
