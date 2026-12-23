import 'dart:math';

import 'pose_frame.dart';
import 'pose_geometry.dart';
import 'rep_counter.dart';

enum PoseStatus {
  /// Ninguém no quadro ou pontos pouco confiáveis.
  notVisible,

  /// Corpo visível, mas não está na horizontal.
  notInPosition,
  tracking,
}

class PushUpReading {
  const PushUpReading(this.status, {this.elbowAngle, this.rep});

  final PoseStatus status;
  final double? elbowAngle;
  final RepEvent? rep;
}

/// Transforma imagens analisadas em repetições de flexão.
class PushUpAnalyzer {
  PushUpAnalyzer({RepThresholds thresholds = RepThresholds.pushUp})
    : counter = RepCounter(thresholds);

  static const minLikelihood = 0.6;

  /// Inclinação máxima ombro-quadril. Evita contar quem só dobra o braço em pé.
  static const maxTorsoInclination = 45.0;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1000);

  static const _smoothingWindow = 3;

  static const _left = [
    BodyPoint.leftShoulder,
    BodyPoint.leftElbow,
    BodyPoint.leftWrist,
    BodyPoint.leftHip,
  ];
  static const _right = [
    BodyPoint.rightShoulder,
    BodyPoint.rightElbow,
    BodyPoint.rightWrist,
    BodyPoint.rightHip,
  ];

  final RepCounter counter;
  final List<double> _recentAngles = [];
  Duration? _lastTracked;

  PushUpReading analyze(PoseFrame frame) {
    final left = _confidence(frame, _left);
    final right = _confidence(frame, _right);
    // De lado, um dos braços fica encoberto: usa o mais visível.
    final side = left >= right ? _left : _right;

    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    final [shoulder, elbow, wrist, hip] = [
      for (final p in side) frame.points[p]!,
    ];
    if (inclination(shoulder, hip, frame.aspectRatio) > maxTorsoInclination) {
      return _lost(frame, PoseStatus.notInPosition);
    }

    _lastTracked = frame.timestamp;
    _recentAngles.add(angleAt(shoulder, elbow, wrist, frame.aspectRatio));
    if (_recentAngles.length > _smoothingWindow) _recentAngles.removeAt(0);
    final angle = _recentAngles.reduce((a, b) => a + b) / _recentAngles.length;

    return PushUpReading(
      PoseStatus.tracking,
      elbowAngle: angle,
      rep: counter.update(angle, frame.timestamp),
    );
  }

  PushUpReading _lost(PoseFrame frame, PoseStatus status) {
    final last = _lastTracked;
    if (last == null || frame.timestamp - last > lostTolerance) {
      counter.interrupt();
      _recentAngles.clear();
    }
    return PushUpReading(status);
  }

  double _confidence(PoseFrame frame, List<BodyPoint> side) =>
      side.map((p) => frame.points[p]?.likelihood ?? 0).reduce(min);
}
