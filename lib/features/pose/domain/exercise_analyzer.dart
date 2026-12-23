import 'dart:math';

import 'exercise.dart';
import 'pose_frame.dart';
import 'pose_geometry.dart';
import 'rep_counter.dart';

enum PoseStatus {
  /// Ninguém no quadro ou pontos pouco confiáveis.
  notVisible,

  /// Corpo visível, mas fora da posição do exercício.
  notInPosition,
  tracking,
}

class ExerciseReading {
  const ExerciseReading(this.status, {this.angle, this.rep});

  final PoseStatus status;
  final double? angle;
  final RepEvent? rep;
}

/// Transforma imagens analisadas em repetições de um exercício.
class ExerciseAnalyzer {
  ExerciseAnalyzer(this.exercise) : counter = RepCounter(exercise);

  static const minLikelihood = 0.6;

  /// Inclinação máxima ombro-quadril. Evita contar quem só dobra o
  /// braço ou levanta o joelho em pé.
  static const maxTorsoInclination = 45.0;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1000);

  static const _smoothingWindow = 3;

  final Exercise exercise;
  final RepCounter counter;
  final List<double> _recentAngles = [];
  Duration? _lastTracked;

  ExerciseReading analyze(PoseFrame frame) {
    final left = _confidence(frame, exercise.left);
    final right = _confidence(frame, exercise.right);
    // De um dos lados o corpo fica encoberto: usa o mais visível.
    final side = left >= right ? exercise.left : exercise.right;

    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    final [shoulder, vertex, end, hip] = [
      for (final p in side) frame.points[p]!,
    ];
    final raw = angleAt(shoulder, vertex, end, frame.aspectRatio);
    // No abdominal o tronco sobe: só precisa estar deitado na posição inicial.
    final mustLie =
        exercise != Exercise.sitUp || raw > exercise.thresholds.extended;
    if (mustLie &&
        inclination(shoulder, hip, frame.aspectRatio) > maxTorsoInclination) {
      return _lost(frame, PoseStatus.notInPosition);
    }

    _lastTracked = frame.timestamp;
    _recentAngles.add(raw);
    if (_recentAngles.length > _smoothingWindow) _recentAngles.removeAt(0);
    final angle = _recentAngles.reduce((a, b) => a + b) / _recentAngles.length;

    return ExerciseReading(
      PoseStatus.tracking,
      angle: angle,
      rep: counter.update(angle, frame.timestamp),
    );
  }

  ExerciseReading _lost(PoseFrame frame, PoseStatus status) {
    final last = _lastTracked;
    if (last == null || frame.timestamp - last > lostTolerance) {
      counter.interrupt();
      _recentAngles.clear();
    }
    return ExerciseReading(status);
  }

  double _confidence(PoseFrame frame, List<BodyPoint> side) =>
      side.map((p) => frame.points[p]?.likelihood ?? 0).reduce(min);
}
