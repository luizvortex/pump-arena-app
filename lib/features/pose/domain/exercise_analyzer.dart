import 'dart:math';

import 'arm_reach.dart';
import 'camera_view.dart';
import 'exercise.dart';
import 'pose_frame.dart';
import 'planted_hands.dart';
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
  ExerciseAnalyzer(this.exercise, {this.view}) : counter = RepCounter(exercise);

  static const minLikelihood = 0.5;

  /// Inclinação máxima do tronco para contar como deitado. Evita contar quem
  /// só dobra o braço ou levanta o joelho em pé.
  static const maxLyingInclination = 45.0;

  /// Mínima para contar como em pé, já que o tronco avança no agachamento.
  static const minStandingInclination = 30.0;

  /// Largura dos ombros, perto da altura deles até as mãos, para contar como
  /// de frente.
  static const _minFacingWidth = 0.3;

  /// Ângulo mínimo entre tronco e coxa na flexão. De quatro no chão, se
  /// ajeitando, ele fica perto de 90.
  static const _minStraightBody = 125.0;

  /// Só troca de braço se o outro estiver bem mais visível: alternar a cada
  /// imagem parece movimento.
  static const _sideMargin = 0.15;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1500);

  /// Suaviza por tempo, não por quantidade: em celular lento, três imagens
  /// já apagariam o fundo da repetição.
  static const _smoothing = Duration(milliseconds: 120);

  static const _leftTorso = [BodyPoint.leftShoulder, BodyPoint.leftHip];
  static const _rightTorso = [BodyPoint.rightShoulder, BodyPoint.rightHip];

  final Exercise exercise;

  /// Só vale na flexão. Nulo: descobre pela imagem.
  final CameraView? view;
  final RepCounter counter;
  final List<({Duration at, double angle})> _recent = [];
  final _arm = ArmReach();
  final _hands = PlantedHands();
  bool _usesLeft = true;
  Duration? _lastTracked;

  ExerciseReading analyze(PoseFrame frame) {
    // De frente o peito encobre o quadril: bastam os braços.
    final facing =
        exercise == Exercise.pushUp &&
        view != CameraView.side &&
        _facingPushUp(frame);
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
    if (exercise == Exercise.pushUp && view == CameraView.front && !facing) {
      return _lost(
        frame,
        max(left, right) < minLikelihood
            ? PoseStatus.notVisible
            : PoseStatus.notInPosition,
      );
    }
    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    // De um dos lados o corpo fica encoberto: usa o mais visível.
    final useLeft = _usesLeft
        ? left >= minLikelihood && right - left < _sideMargin
        : right < minLikelihood || left - right >= _sideMargin;
    final switched = useLeft != _usesLeft;
    _usesLeft = useLeft;
    var raw = _angle(frame, useLeft ? exercise.left : exercise.right);
    // O cotovelo aberto aponta para a câmera e engana o ângulo.
    if (exercise == Exercise.pushUp) {
      final [shoulder, elbow, wrist] = [
        for (final p in useLeft ? exercise.left : exercise.right)
          frame.points[p]!,
      ];
      if (switched) _arm.reset();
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
      Posture.lying =>
        torso <= maxLyingInclination &&
            (facing || _straightBody(frame, useLeft)),
      Posture.lyingAtStart =>
        torso <= maxLyingInclination || raw <= exercise.thresholds.extended,
      Posture.standing => torso >= minStandingInclination,
    };
    if (!inPosition) return _lost(frame, PoseStatus.notInPosition);

    if (exercise == Exercise.pushUp) {
      final wrist = (useLeft ? exercise.left : exercise.right).last;
      if (_hands.moved(wrist, _arm.length, frame)) counter.interrupt();
    }

    _lastTracked = frame.timestamp;
    _recent
      ..removeWhere((r) => frame.timestamp - r.at > _smoothing)
      ..add((at: frame.timestamp, angle: raw));
    final angle = _recent.fold(0.0, (sum, r) => sum + r.angle) / _recent.length;

    return ExerciseReading(
      PoseStatus.tracking,
      angle: angle,
      rep: counter.update(
        angle,
        frame.timestamp,
        valid: exercise != Exercise.pushUp || _hands.settledAt(frame.timestamp),
      ),
    );
  }

  ExerciseReading _lost(PoseFrame frame, PoseStatus status) {
    final last = _lastTracked;
    if (last == null || frame.timestamp - last > lostTolerance) {
      counter.interrupt();
      _recent.clear();
      _arm.reset();
      _hands.reset();
    }
    return ExerciseReading(status);
  }

  /// Tronco e coxas em linha. Sem ver o joelho, vale o resto do corpo.
  bool _straightBody(PoseFrame frame, bool left) {
    final joints = left ? Exercise.sitUp.left : Exercise.sitUp.right;
    if ((frame.points[joints.last]?.likelihood ?? 0) < minLikelihood) {
      return true;
    }
    return _angle(frame, joints) >= _minStraightBody;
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
