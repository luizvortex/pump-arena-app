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

  /// Inclinação máxima do tronco para contar como deitado. Evita contar quem
  /// só dobra o braço ou levanta o joelho em pé.
  static const maxLyingInclination = 45.0;

  /// Mínima para contar como em pé, já que o tronco avança no agachamento.
  static const minStandingInclination = 30.0;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1000);

  static const _smoothingWindow = 3;

  static const _leftTorso = [BodyPoint.leftShoulder, BodyPoint.leftHip];
  static const _rightTorso = [BodyPoint.rightShoulder, BodyPoint.rightHip];

  final Exercise exercise;
  final RepCounter counter;
  final List<double> _recentAngles = [];
  Duration? _lastTracked;

  ExerciseReading analyze(PoseFrame frame) {
    final left = _confidence(frame, exercise.left, _leftTorso);
    final right = _confidence(frame, exercise.right, _rightTorso);
    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    // De um dos lados o corpo fica encoberto: usa o mais visível.
    final useLeft = left >= right;
    var raw = _angle(frame, useLeft ? exercise.left : exercise.right);
    // Agachar dobra as duas pernas. Com ambas à vista vale a mais esticada,
    // para não contar quem levanta só um joelho.
    if (exercise == Exercise.squat && min(left, right) >= minLikelihood) {
      raw = max(raw, _angle(frame, useLeft ? exercise.right : exercise.left));
    }

    final [shoulder, hip] = useLeft ? _leftTorso : _rightTorso;
    final torso = inclination(
      frame.points[shoulder]!,
      frame.points[hip]!,
      frame.aspectRatio,
    );
    final inPosition = switch (exercise.posture) {
      Posture.lying => torso <= maxLyingInclination,
      Posture.lyingAtStart =>
        torso <= maxLyingInclination || raw <= exercise.thresholds.extended,
      Posture.standing => torso >= minStandingInclination,
    };
    if (!inPosition) return _lost(frame, PoseStatus.notInPosition);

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

  double _angle(PoseFrame frame, List<BodyPoint> joints) {
    final [a, vertex, b] = [for (final p in joints) frame.points[p]!];
    return angleAt(a, vertex, b, frame.aspectRatio);
  }

  double _confidence(
    PoseFrame frame,
    List<BodyPoint> joints,
    List<BodyPoint> torso,
  ) => [
    ...joints,
    ...torso,
  ].map((p) => frame.points[p]?.likelihood ?? 0).reduce(min);
}
