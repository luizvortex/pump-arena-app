import 'dart:convert';

/// Cópia do que o app guarda no aparelho, como vai para a conta.
class SaveData {
  SaveData(Map<String, Object> values, {this.health = true})
    : values = health ? values : _withoutHealth(values);

  factory SaveData.fromJson(Map<String, Object?> json) => SaveData({
    if (json['values'] case final Map<String, Object?> saved)
      for (final MapEntry(:key, :value) in saved.entries)
        if (owns(key))
          key: ?switch (value) {
            final String text => text,
            final List<Object?> list => [...list.whereType<String>()],
            _ => null,
          },
  }, health: json['health'] == true);

  static const hunterKey = 'cacador-2';
  static const _workoutsKey = 'treinos';
  static const _daysKey = 'dias';
  static const _routineKey = 'rotina';
  static const _keys = {
    hunterKey,
    'classe',
    _workoutsKey,
    'pontos',
    _daysKey,
    _routineKey,
    'rank',
  };
  static const _bodyKeys = ['age', 'height', 'weight', 'goal', 'target'];
  static const _publicDayKeys = ['resting', 'workout'];

  /// O que pertence ao progresso; o resto é do aparelho.
  static bool owns(String key) =>
      _keys.contains(key) || key.startsWith('progresso.');

  /// Textos ou listas de textos, pela chave em que ficam no aparelho.
  final Map<String, Object> values;

  /// Se inclui corpo, sono, alimentação e tarefas.
  final bool health;

  bool get isEmpty => !values.containsKey(hunterKey);

  /// Tem peso, altura e idade; sem eles o app usaria números de exemplo.
  bool get hasBody => _map(values[hunterKey]).containsKey('weight');

  Map<String, Object?> toJson() => {
    'health': health,
    'values': {
      for (final key in values.keys.toList()..sort()) key: values[key],
    },
  };

  /// Sempre igual para o mesmo conteúdo, para comparar cópias.
  late final String text = jsonEncode(toJson());

  String get name => '${_map(values[hunterKey])['name'] ?? ''}';

  List<Object?> get _workouts => switch (values[_workoutsKey]) {
    final List<Object?> list => list,
    _ => const [],
  };
  int get workouts => _workouts.length;

  /// Completa com os dados de saúde de [local], quando a conta não os tem.
  SaveData withHealthOf(SaveData? local) {
    if (health || local == null) return this;
    final days = _map(values[_daysKey]);
    final body = _map(local.values[hunterKey]);
    return SaveData({
      ...values,
      if (!isEmpty)
        hunterKey: jsonEncode({
          for (final key in _bodyKeys)
            if (body.containsKey(key)) key: body[key],
          ..._map(values[hunterKey]),
        }),
      _daysKey: jsonEncode({
        for (final MapEntry(:key, :value) in _map(
          local.values[_daysKey],
        ).entries)
          key: value,
        for (final MapEntry(:key, :value) in days.entries)
          key: {..._mapOf(_map(local.values[_daysKey])[key]), ..._mapOf(value)},
      }),
      _routineKey: ?local.values[_routineKey],
    });
  }

  static Map<String, Object> _withoutHealth(Map<String, Object> values) => {
    for (final MapEntry(:key, :value) in values.entries)
      if (key == hunterKey)
        key: jsonEncode(
          {..._map(value)}..removeWhere((k, _) => _bodyKeys.contains(k)),
        )
      else if (key == _daysKey)
        key: jsonEncode({
          for (final day in _map(value).entries)
            day.key: {for (final k in _publicDayKeys) k: ?_mapOf(day.value)[k]},
        })
      else if (key != _routineKey)
        key: value,
  };

  static Map<String, Object?> _mapOf(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  static Map<String, Object?> _map(Object? text) {
    if (text is! String) return const {};
    try {
      return _mapOf(jsonDecode(text));
    } on FormatException {
      return const {};
    }
  }
}
