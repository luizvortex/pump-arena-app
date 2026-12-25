import '../../food/domain/meal.dart';
import 'habit.dart';

/// O que foi cumprido em um dia.
class DayLog {
  const DayLog({
    this.habits = const {},
    this.tasks = const {},
    this.resting = false,
    this.workoutDone = false,
    this.meals = const [],
  });

  factory DayLog.fromJson(Map<String, Object?> json) => DayLog(
    habits: {
      if (json['habits'] case final Map<String, Object?> saved)
        for (final h in Habit.values)
          if (saved[h.name] case final int n when n > 0) h: n.clamp(0, h.goal),
    },
    tasks: {
      if (json['tasks'] case final List<Object?> saved)
        ...saved.whereType<String>(),
    },
    resting: json['resting'] == true,
    workoutDone: json['workout'] == true,
    meals: [
      if (json['meals'] case final List<Object?> saved)
        for (final meal in saved) ?Meal.fromJson(meal),
    ],
  );

  static const workoutXp = 40;
  static const taskXp = 10;
  static const maxTasks = 3;
  static const chestXp = 20;

  /// Só no dia com treino pela câmera: o que é apenas marcado não vira ouro.
  static const chestGold = 50;

  final Map<Habit, int> habits;

  /// Tarefas pessoais cumpridas, pelo nome.
  final Set<String> tasks;
  final bool resting;

  /// A meta de repetições foi atingida.
  final bool workoutDone;

  final List<Meal> meals;

  /// Gramas de proteína das refeições.
  int get protein => meals.fold<int>(0, (sum, m) => sum + m.protein);

  int count(Habit habit) => habits[habit] ?? 0;
  bool isDone(Habit habit) => count(habit) >= habit.goal;

  bool get _bodyDone => workoutDone || (resting && isDone(Habit.stretch));

  /// Missões do dia cumpridas, de [chestGoal].
  int get chestCount =>
      (_bodyDone ? 1 : 0) + Habit.routine.where(isDone).length;
  static final chestGoal = 1 + Habit.routine.length;
  bool get chestOpen => chestCount == chestGoal;

  int get tasksDone => tasks.length.clamp(0, maxTasks);

  /// Conferido pela câmera.
  int get trainingXp => workoutDone ? workoutXp : 0;

  /// Marcado pela pessoa.
  int get routineXp =>
      habits.keys.where(isDone).fold<int>(0, (sum, h) => sum + h.xp) +
      tasksDone * taskXp +
      (chestOpen ? chestXp : 0);

  int get xp => trainingXp + routineXp;

  int get gold => chestOpen && workoutDone ? chestGold : 0;

  DayLog copyWith({
    Map<Habit, int>? habits,
    Set<String>? tasks,
    bool? resting,
    bool? workoutDone,
    List<Meal>? meals,
  }) => DayLog(
    habits: habits ?? this.habits,
    tasks: tasks ?? this.tasks,
    resting: resting ?? this.resting,
    workoutDone: workoutDone ?? this.workoutDone,
    meals: meals ?? this.meals,
  );

  DayLog change(Habit habit, int by) => copyWith(
    habits: {...habits, habit: (count(habit) + by).clamp(0, habit.goal)},
  );

  /// Comer mais nunca desfaz a missão, mesmo se a meta subiu depois.
  DayLog addMeal(Meal meal, int goal) {
    final after = copyWith(meals: [...meals, meal]);
    return isDone(Habit.protein) ? after : after._checkProtein(goal);
  }

  /// Apagar uma refeição desfaz a missão se a meta deixar de ser atingida.
  DayLog removeMeal(DateTime at, int goal) => copyWith(
    meals: [
      for (final m in meals)
        if (m.at != at) m,
    ],
  )._checkProtein(goal);

  DayLog _checkProtein(int goal) =>
      copyWith(habits: {...habits, Habit.protein: protein >= goal ? 1 : 0});

  DayLog toggleTask(String task) => copyWith(
    tasks: tasks.contains(task) ? ({...tasks}..remove(task)) : {...tasks, task},
  );

  /// Voltar ao treino desfaz o alongamento, que só vale no descanso.
  DayLog rest(bool resting) => copyWith(
    resting: resting,
    habits: resting ? habits : ({...habits}..remove(Habit.stretch)),
  );

  Map<String, Object?> toJson() => {
    'habits': {
      for (final MapEntry(:key, :value) in habits.entries)
        if (value > 0) key.name: value,
    },
    'tasks': [...tasks],
    'resting': resting,
    'workout': workoutDone,
    'meals': [for (final meal in meals) meal.toJson()],
  };
}
