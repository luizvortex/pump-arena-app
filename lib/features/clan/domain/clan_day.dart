import '../../pose/domain/exercise.dart';
import '../../progress/domain/workout.dart';

/// O dia dos golpes, como no servidor: o de Brasília (UTC-3, sem horário de
/// verão), qualquer que seja o fuso do aparelho.
DateTime clanDay(DateTime at) =>
    Workout.dayOf(at.toUtc().subtract(const Duration(hours: 3)));

/// Repetições de [workouts] no dia do clã em que [now] está.
Map<Exercise, int> clanReps(Iterable<Workout> workouts, DateTime now) {
  final today = clanDay(now);
  final counts = <Exercise, int>{};
  for (final w in workouts.where((w) => clanDay(w.startedAt) == today)) {
    for (final MapEntry(:key, :value) in w.reps.entries) {
      counts[key] = (counts[key] ?? 0) + value;
    }
  }
  return counts;
}
