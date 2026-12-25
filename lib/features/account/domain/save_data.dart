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

  /// O contrário de [text]; nulo se não der para ler.
  static SaveData? parse(String text) {
    final json = _map(text);
    return json['values'] is Map<String, Object?>
        ? SaveData.fromJson(json)
        : null;
  }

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

  /// Sempre igual para o mesmo conteúdo, para comparar cópias: juntar dias
  /// ou gravar de novo muda a ordem das chaves, não o progresso.
  late final String text = jsonEncode({
    ...toJson(),
    'values': {
      for (final key in values.keys.toList()..sort())
        key: switch (values[key]) {
          final List<Object?> list => [for (final line in list) _tidy(line)],
          final value => _tidy(value),
        },
    },
  });

  static Object? _tidy(Object? value) {
    final map = _map(value);
    return map.isEmpty ? value : jsonEncode(_sorted(map));
  }

  static Object? _sorted(Object? json) => switch (json) {
    final Map<String, Object?> map => {
      for (final key in map.keys.toList()..sort()) key: _sorted(map[key]),
    },
    final List<Object?> list => [for (final item in list) _sorted(item)],
    _ => json,
  };

  String get name => '${_map(values[hunterKey])['name'] ?? ''}';

  List<Object?> get _workouts => switch (values[_workoutsKey]) {
    final List<Object?> list => list,
    _ => const [],
  };
  int get workouts => _workouts.length;

  /// Completa com os dados de saúde de [local], quando a conta não os tem.
  /// Só nos dias deste progresso: os outros dias são do que foi deixado.
  SaveData withHealthOf(SaveData? local) {
    if (health || local == null) return this;
    final days = _map(local.values[_daysKey]);
    final body = _map(local.values[hunterKey]);
    return SaveData({
      ...values,
      if (!isEmpty)
        hunterKey: jsonEncode({
          for (final key in _bodyKeys)
            if (body.containsKey(key)) key: body[key],
          ..._map(values[hunterKey]),
        }),
      if (values.containsKey(_daysKey))
        _daysKey: jsonEncode({
          for (final MapEntry(:key, :value) in _map(values[_daysKey]).entries)
            key: {
              for (final MapEntry(key: name, value: own) in _mapOf(
                days[key],
              ).entries)
                if (!_publicDayKeys.contains(name)) name: own,
              ..._mapOf(value),
            },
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
