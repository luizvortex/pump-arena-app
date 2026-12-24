import 'exercise.dart';

/// Músculos que o app mostra ao apresentar um exercício.
enum Muscle {
  chest('Peito'),
  triceps('Tríceps', back: true),
  shoulders('Ombros'),
  abs('Abdômen'),
  obliques('Oblíquos'),
  hipFlexors('Quadril'),
  thighs('Coxas'),
  glutes('Glúteos', back: true),
  calves('Panturrilhas', back: true);

  const Muscle(this.label, {this.back = false});

  final String label;

  /// Só se vê de costas.
  final bool back;

  static List<Muscle> of(Exercise exercise) => switch (exercise) {
    Exercise.pushUp => const [chest, triceps, shoulders],
    Exercise.sitUp => const [abs, obliques, hipFlexors],
    Exercise.squat => const [thighs, glutes, calves],
  };
}
