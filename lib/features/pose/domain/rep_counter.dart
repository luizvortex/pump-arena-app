/// Limiares, em graus, que definem uma repetição.
class RepThresholds {
  const RepThresholds({
    required this.bent,
    required this.extended,
    required this.full,
  });

  /// Ponto de partida do documento técnico; calibrar com usuários reais.
  static const pushUp = RepThresholds(bent: 90, extended: 160, full: 65);

  final double bent;
  final double extended;

  /// Ângulo da amplitude máxima.
  final double full;

  /// Quanto a descida entrou na zona de poder: 0 = só o bastante para valer,
  /// 1 = amplitude máxima. É a base para as regras de dano e crítico.
  double amplitude(double angle) =>
      ((bent - angle) / (bent - full)).clamp(0.0, 1.0);
}

enum RepPhase {
  /// Ainda não viu a posição inicial (estendida).
  waiting,
  up,
  down,
}

/// Uma repetição completa.
class RepEvent {
  const RepEvent({
    required this.number,
    required this.minAngle,
    required this.amplitude,
    required this.duration,
  });

  final int number;

  /// Menor ângulo atingido: quanto menor, mais funda a repetição.
  final double minAngle;

  /// De 0 a 1; veja [RepThresholds.amplitude].
  final double amplitude;
  final Duration duration;
}

/// Conta ciclos estendido -> dobrado -> estendido.
class RepCounter {
  RepCounter(this.thresholds);

  /// Mais rápido que isso é ruído da detecção, não uma repetição.
  static const minDuration = Duration(milliseconds: 400);

  final RepThresholds thresholds;

  RepPhase _phase = RepPhase.waiting;
  int _reps = 0;
  double _minAngle = 180;
  Duration _leftTopAt = Duration.zero;

  RepPhase get phase => _phase;
  int get reps => _reps;

  /// Alimenta com um novo ângulo; devolve o evento se fechou uma repetição.
  RepEvent? update(double angle, Duration timestamp) {
    final extended = angle > thresholds.extended;

    switch (_phase) {
      case RepPhase.waiting:
        if (extended) {
          _phase = RepPhase.up;
          _leftTopAt = timestamp;
        }
      case RepPhase.up:
        if (extended) {
          _leftTopAt = timestamp;
        } else if (angle < thresholds.bent) {
          _phase = RepPhase.down;
          _minAngle = angle;
        }
      case RepPhase.down:
        if (angle < _minAngle) _minAngle = angle;
        if (extended) {
          final duration = timestamp - _leftTopAt;
          _phase = RepPhase.up;
          _leftTopAt = timestamp;
          if (duration < minDuration) return null;
          return RepEvent(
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
