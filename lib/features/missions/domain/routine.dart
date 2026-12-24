import '../../../core/utils/pick_time.dart';
import '../../food/domain/protein_goal.dart';
import '../../reminders/domain/reminders.dart';
import 'day_log.dart';

/// O que a pessoa escolheu para o seu dia a dia.
class Routine {
  const Routine({
    this.tasks = const [],
    this.bedtime = defaultBedtime,
    this.protein,
    this.reminders = const Reminders(),
  });

  factory Routine.fromJson(Map<String, Object?> json) => Routine(
    tasks: [
      if (json['tasks'] case final List<Object?> saved)
        ...saved.whereType<String>().take(DayLog.maxTasks),
    ],
    bedtime: switch (json['bedtime']) {
      final int minutes => minutes.clamp(0, 24 * 60 - 1),
      _ => defaultBedtime,
    },
    protein: switch (json['protein']) {
      final int grams => ProteinGoal.clamp(grams),
      _ => null,
    },
    reminders: switch (json['reminders']) {
      final Map<String, Object?> saved => Reminders.fromJson(saved),
      _ => const Reminders(),
    },
  );

  static const defaultBedtime = 22 * 60 + 30;
  static const maxTaskLength = 40;

  /// Tarefas que se repetem todo dia.
  final List<String> tasks;

  /// Hora de dormir, em minutos desde a meia-noite.
  final int bedtime;

  /// Meta de proteína escolhida, em gramas; nula para seguir a sugerida.
  final int? protein;
  final Reminders reminders;

  Routine _with({
    List<String>? tasks,
    int? bedtime,
    int? protein,
    Reminders? reminders,
  }) => Routine(
    tasks: tasks ?? this.tasks,
    bedtime: bedtime ?? this.bedtime,
    protein: protein ?? this.protein,
    reminders: reminders ?? this.reminders,
  );

  String get bedtimeLabel => timeLabel(bedtime);

  bool get isFull => tasks.length >= DayLog.maxTasks;

  /// Ignora nome vazio, repetido ou além do limite.
  Routine addTask(String name) {
    final task = name.trim();
    if (task.isEmpty || isFull || tasks.contains(task)) return this;
    return _with(tasks: [...tasks, task]);
  }

  Routine removeTask(String task) => _with(
    tasks: [
      for (final t in tasks)
        if (t != task) t,
    ],
  );

  Routine withBedtime(int minutes) => _with(bedtime: minutes);
  Routine withReminders(Reminders reminders) => _with(reminders: reminders);
  Routine withProtein(int grams) => _with(protein: grams);

  Map<String, Object?> toJson() => {
    'tasks': tasks,
    'bedtime': bedtime,
    'protein': protein,
    'reminders': reminders.toJson(),
  };
}
