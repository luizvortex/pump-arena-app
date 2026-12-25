import 'exercise.dart';

enum RepPhase {
  /// Ainda não viu a posição inicial (estendida).
  waiting,

  /// Pronto para o esforço: braços esticados ou costas no chão.
  extended,
  bent,
}

/// Uma repetição completa.
class RepEvent {
  const RepEvent({
    required this.exercise,
    required this.number,
    required this.minAngle,
    required this.amplitude,
    required this.duration,
  });

  final Exercise exercise;
  final int number;

  /// Menor ângulo atingido: quanto menor, mais funda a repetição.
  final double minAngle;

  /// De 0 a 1; veja [RepThresholds.amplitude].
  final double amplitude;
  final Duration duration;
}

/// Conta ciclos estendido -> dobrado -> estendido.
class RepCounter {
  RepCounter(this.exercise);

  /// Mais rápido que isso é ruído da detecção, não uma repetição.
  static const minDuration = Duration(milliseconds: 400);

  final Exercise exercise;

  RepPhase _phase = RepPhase.waiting;
  int _reps = 0;
  double _minAngle = 180;
  Duration _leftTopAt = Duration.zero;

  RepPhase get phase => _phase;
  int get reps => _reps;

  /// Alimenta com um novo ângulo; devolve o evento se fechou uma repetição.
  /// Com [valid] falso o movimento é acompanhado, mas não conta. [extended]
  /// diz se está na posição inicial, quando o ângulo sozinho não basta.
  RepEvent? update(
    double angle,
    Duration timestamp, {
    bool valid = true,
    bool? extended,
  }) {
    final thresholds = exercise.thresholds;
    extended ??= angle > thresholds.extended;

    switch (_phase) {
      case RepPhase.waiting:
        if (extended) {
          _phase = RepPhase.extended;
          _leftTopAt = timestamp;
        }
      case RepPhase.extended:
        if (extended) {
          _leftTopAt = timestamp;
        } else if (angle < thresholds.bent) {
          _phase = RepPhase.bent;
          _minAngle = angle;
        }
      case RepPhase.bent:
        if (angle < _minAngle) _minAngle = angle;
        if (extended) {
          final duration = timestamp - _leftTopAt;
          _phase = RepPhase.extended;
          _leftTopAt = timestamp;
          if (duration < minDuration || !valid) return null;
          return RepEvent(
            exercise: exercise,
            number: ++_reps,
            minAngle: _minAngle,
            amplitude: thresholds.amplitude(_minAngle),
            duration: duration,
          );
        }
    }
    return null;
  }

  /// Descarta a repetição em andamento, mantendo o total.
  void interrupt() => _phase = RepPhase.waiting;
}
