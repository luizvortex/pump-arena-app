import 'dart:math';

import 'rep_counter.dart';

enum HeatLevel { cold, warm, burning, fury }

/// O "fogo" do treino: cresce com flexões fundas seguidas, cai pela metade
/// numa flexão rasa e apaga quando o usuário para.
class HeatMeter {
  /// Cotovelo até aqui conta como boa amplitude (a flexão válida exige 90).
  static const deepAngle = 80.0;

  static const holdTime = Duration(seconds: 4);
  static const fadeTime = Duration(seconds: 3);

  static const _burningStreak = 3;
  static const _furyStreak = 6;

  int _streak = 0;
  double _peak = 0;
  Duration _lastRep = Duration.zero;

  static bool isDeep(RepEvent rep) => rep.minAngle <= deepAngle;

  void register(RepEvent rep, Duration timestamp) {
    final current = intensityAt(timestamp);
    if (current == 0) _streak = 0;
    if (isDeep(rep)) {
      _streak++;
      _peak = max(current, min(1, 0.25 + 0.75 * _streak / _furyStreak));
    } else {
      _streak = 0;
      _peak = current / 2;
    }
    _lastRep = timestamp;
  }

  /// De 0 (apagado) a 1 (fúria).
  double intensityAt(Duration timestamp) {
    final idle = timestamp - _lastRep - holdTime;
    if (idle <= Duration.zero) return _peak;
    return _peak * max(0, 1 - idle.inMilliseconds / fadeTime.inMilliseconds);
  }

  HeatLevel levelAt(Duration timestamp) {
    if (_streak == 0 || intensityAt(timestamp) == 0) return HeatLevel.cold;
    if (_streak >= _furyStreak) return HeatLevel.fury;
    if (_streak >= _burningStreak) return HeatLevel.burning;
    return HeatLevel.warm;
  }
}
