/// Os avisos que a pessoa ligou. Todos começam desligados.
class Reminders {
  const Reminders({
    this.workout = false,
    this.workoutAt = defaultWorkoutAt,
    this.water = false,
    this.sleep = false,
  });

  factory Reminders.fromJson(Map<String, Object?> json) => Reminders(
    workout: json['workout'] == true,
    workoutAt: switch (json['workoutAt']) {
      final int minutes => minutes.clamp(0, 24 * 60 - 1),
      _ => defaultWorkoutAt,
    },
    water: json['water'] == true,
    sleep: json['sleep'] == true,
  );

  static const defaultWorkoutAt = 18 * 60;

  final bool workout;

  /// Hora do treino, em minutos desde a meia-noite.
  final int workoutAt;
  final bool water;

  /// Meia hora antes da hora de dormir da rotina.
  final bool sleep;

  bool get any => workout || water || sleep;

  Reminders copyWith({
    bool? workout,
    int? workoutAt,
    bool? water,
    bool? sleep,
  }) => Reminders(
    workout: workout ?? this.workout,
    workoutAt: workoutAt ?? this.workoutAt,
    water: water ?? this.water,
    sleep: sleep ?? this.sleep,
  );

  Map<String, Object?> toJson() => {
    'workout': workout,
    'workoutAt': workoutAt,
    'water': water,
    'sleep': sleep,
  };
}
