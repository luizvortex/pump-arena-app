import 'avatar.dart';
import 'hunter_class.dart';

/// De onde a pessoa parte. Serve para ajustar as primeiras missões.
enum Experience {
  beginner('Estou começando', 'Pouco ou nenhum treino'),
  returning('Estou voltando', 'Já treinei, mas parei'),
  regular('Já treino', 'Toda semana');

  const Experience(this.label, this.detail);

  final String label;
  final String detail;
}

enum Goal {
  strength('Ficar mais forte', 'Mais repetições, mais controle'),
  loseWeight('Perder peso', 'Devagar e com constância'),
  gainWeight('Ganhar massa', 'Força, comida e descanso'),
  routine('Criar rotina', 'Treinar toda semana, sem falhar');

  const Goal(this.label, this.detail);

  final String label;
  final String detail;

  bool get changesWeight => this == loseWeight || this == gainWeight;
}

/// Registro do jogador. Peso, altura e idade só vão para a conta com permissão.
class Hunter {
  const Hunter({
    required this.name,
    this.experience = Experience.beginner,
    this.daysPerWeek = 3,
    this.age = 25,
    this.heightCm = 170,
    this.weightKg = 70,
    this.goal = Goal.strength,
    this.targetWeightKg,
    this.avatar = const Avatar(),
    this.hunterClass = HunterClass.warrior,
  });

  factory Hunter.fromJson(Map<String, Object?> json) {
    T byName<T extends Enum>(List<T> values, String key) => values.firstWhere(
      (value) => value.name == json[key],
      orElse: () => values.first,
    );
    num number(String key, num fallback) => switch (json[key]) {
      final num value => value,
      _ => fallback,
    };
    return Hunter(
      name: json['name']! as String,
      experience: byName(Experience.values, 'experience'),
      daysPerWeek: number('days', 3).toInt().clamp(minDays, maxDays),
      age: number('age', 25).toInt().clamp(minAge, maxAge),
      heightCm: number('height', 170).toInt().clamp(minHeight, maxHeight),
      weightKg: number('weight', 70).toInt().clamp(minWeight, maxWeight),
      goal: byName(Goal.values, 'goal'),
      targetWeightKg: (json['target'] as num?)?.toInt(),
      avatar: switch (json['avatar']) {
        final Map<String, Object?> saved => Avatar.fromJson(saved),
        _ => const Avatar(),
      },
      hunterClass: byName(HunterClass.values, 'class'),
    );
  }

  static const maxNameLength = 16;
  static const minDays = 2;

  /// Sempre sobra ao menos um dia de descanso.
  static const maxDays = 6;

  /// Provisório: a idade mínima ainda é uma decisão em aberto.
  static const minAge = 18;
  static const maxAge = 90;
  static const minHeight = 130;
  static const maxHeight = 220;
  static const minWeight = 35;
  static const maxWeight = 220;

  final String name;
  final Experience experience;
  final int daysPerWeek;
  final int age;
  final int heightCm;
  final int weightKg;
  final Goal goal;

  /// Só para metas que mexem no peso.
  final int? targetWeightKg;
  final Avatar avatar;
  final HunterClass hunterClass;

  Map<String, Object?> toJson() => {
    'name': name,
    'experience': experience.name,
    'days': daysPerWeek,
    'age': age,
    'height': heightCm,
    'weight': weightKg,
    'goal': goal.name,
    'target': targetWeightKg,
    'avatar': avatar.toJson(),
    'class': hunterClass.name,
  };
}
