import 'dart:math';

import 'arm_reach.dart';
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

  /// Largura dos ombros, perto da altura deles até as mãos, para contar como
  /// de frente.
  static const _minFacingWidth = 0.3;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1000);

  /// Suaviza por tempo, não por quantidade: em celular lento, três imagens
  /// já apagariam o fundo da repetição.
  static const _smoothing = Duration(milliseconds: 120);

  static const _leftTorso = [BodyPoint.leftShoulder, BodyPoint.leftHip];
  static const _rightTorso = [BodyPoint.rightShoulder, BodyPoint.rightHip];

  final Exercise exercise;
  final RepCounter counter;
  final List<({Duration at, double angle})> _recent = [];
  final _arm = ArmReach();
  Duration? _lastTracked;

  ExerciseReading analyze(PoseFrame frame) {
    // De frente o peito encobre o quadril: bastam os braços.
    final facing = exercise == Exercise.pushUp && _facingPushUp(frame);
    final left = _confidence(
      frame,
      exercise.left,
      facing ? const [] : _leftTorso,
    );
    final right = _confidence(
      frame,
      exercise.right,
      facing ? const [] : _rightTorso,
    );
    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    // De um dos lados o corpo fica encoberto: usa o mais visível.
    final useLeft = left >= right;
    var raw = _angle(frame, useLeft ? exercise.left : exercise.right);
    // O cotovelo aberto aponta para a câmera e engana o ângulo.
    if (exercise == Exercise.pushUp) {
      final [shoulder, elbow, wrist] = [
        for (final p in useLeft ? exercise.left : exercise.right)
          frame.points[p]!,
      ];
      raw = _arm.elbow(raw, shoulder, elbow, wrist, frame);
    }
    // Agachar dobra as duas pernas. Com ambas à vista vale a mais esticada,
    // para não contar quem levanta só um joelho.
    if (exercise == Exercise.squat && min(left, right) >= minLikelihood) {
      raw = max(raw, _angle(frame, useLeft ? exercise.right : exercise.left));
    }

    final [shoulder, hip] = useLeft ? _leftTorso : _rightTorso;
    final torso = facing
        ? 0.0
        : inclination(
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
    _recent
      ..removeWhere((r) => frame.timestamp - r.at > _smoothing)
      ..add((at: frame.timestamp, angle: raw));
    final angle = _recent.fold(0.0, (sum, r) => sum + r.angle) / _recent.length;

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
      _recent.clear();
      _arm.reset();
    }
    return ExerciseReading(status);
  }

  /// Em flexão, de frente para o celular no chão: os dois braços à vista, os
  /// ombros abertos e as mãos mais embaixo na imagem que os joelhos. Em pé ou
  /// sentado, os joelhos ficam abaixo das mãos.
  static bool _facingPushUp(PoseFrame frame) {
    const arms = [
      BodyPoint.leftShoulder,
      BodyPoint.rightShoulder,
      BodyPoint.leftElbow,
      BodyPoint.rightElbow,
      BodyPoint.leftWrist,
      BodyPoint.rightWrist,
    ];
    if (arms.any((p) => (frame.points[p]?.likelihood ?? 0) < minLikelihood)) {
      return false;
    }
    final [ls, rs, _, _, lw, rw] = [for (final p in arms) frame.points[p]!];
    // Os joelhos podem estar encobertos: vale a posição estimada.
    final knees = [
      ?frame.points[BodyPoint.leftKnee],
      ?frame.points[BodyPoint.rightKnee],
    ];
    if (knees.length < 2) return false;
    final width = (ls.x - rs.x).abs() * frame.aspectRatio;
    final height = min(lw.y, rw.y) - max(ls.y, rs.y);
    return height > 0 &&
        width > height * _minFacingWidth &&
        min(lw.y, rw.y) > max(knees.first.y, knees.last.y);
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
