import 'day_log.dart';

/// O que a pessoa escolheu para o seu dia a dia.
class Routine {
  const Routine({this.tasks = const [], this.bedtime = defaultBedtime});

  factory Routine.fromJson(Map<String, Object?> json) => Routine(
    tasks: [
      if (json['tasks'] case final List<Object?> saved)
        ...saved.whereType<String>().take(DayLog.maxTasks),
    ],
    bedtime: switch (json['bedtime']) {
      final int minutes => minutes.clamp(0, 24 * 60 - 1),
      _ => defaultBedtime,
    },
  );

  static const defaultBedtime = 22 * 60 + 30;
  static const maxTaskLength = 40;

  /// Tarefas que se repetem todo dia.
  final List<String> tasks;

  /// Hora de dormir, em minutos desde a meia-noite.
  final int bedtime;

  String get bedtimeLabel =>
      '${'${bedtime ~/ 60}'.padLeft(2, '0')}:'
      '${'${bedtime % 60}'.padLeft(2, '0')}';

  bool get isFull => tasks.length >= DayLog.maxTasks;

  /// Ignora nome vazio, repetido ou além do limite.
  Routine addTask(String name) {
    final task = name.trim();
    if (task.isEmpty || isFull || tasks.contains(task)) return this;
    return Routine(tasks: [...tasks, task], bedtime: bedtime);
  }

  Routine removeTask(String task) => Routine(
    tasks: [
      for (final t in tasks)
        if (t != task) t,
    ],
    bedtime: bedtime,
  );

  Routine withBedtime(int minutes) => Routine(tasks: tasks, bedtime: minutes);

  Map<String, Object?> toJson() => {'tasks': tasks, 'bedtime': bedtime};
}
