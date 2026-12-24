import 'dart:async';
import 'dart:math';

import '../domain/exercise.dart';
import '../domain/pose_frame.dart';
import '../domain/pose_source.dart';

/// Atleta virtual visto de lado. Permite ver e testar o treino sem
/// câmera (navegador, emulador).
class SimulatedPoseSource implements PoseSource {
  SimulatedPoseSource({
    this.aspectRatio = 2 / 3,
    this.isResting,
    this.exercise,
  });

  static const _interval = Duration(milliseconds: 50);
  static const _repSeconds = 2.4;

  /// Começa rasa e vai aprofundando, para mostrar a zona de poder e o fogo.
  static const _depths = [0.775, 0.88, 0.925, 0.955, 1.0, 1.04];

  final double aspectRatio;

  /// Instantes, em segundos, em que o atleta fica parado em cima.
  final bool Function(double seconds)? isResting;

  /// O que fazer agora; sem ele, flexão.
  final Exercise Function()? exercise;
  final _controller = StreamController<PoseFrame>.broadcast();
  Timer? _timer;
  int _tick = 0;

  @override
  Stream<PoseFrame> get frames => _controller.stream;

  @override
  Future<void> start() async {
    _timer ??= Timer.periodic(_interval, (_) {
      final t = _interval * _tick++;
      final seconds = t.inMilliseconds / 1000;
      final rep = seconds ~/ _repSeconds;
      final maxDepth = isResting?.call(seconds) ?? false
          ? 0.0
          : _depths[min(rep, _depths.length - 1)];
      final depth = maxDepth * (1 - cos(2 * pi * seconds / _repSeconds)) / 2;
      _controller.add(
        exerciseFrame(
          exercise?.call() ?? Exercise.pushUp,
          depth: depth,
          aspectRatio: aspectRatio,
          timestamp: t,
        ),
      );
    });
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}

/// Pose do [exercise] vista de lado. [depth]: 0 = início, 1 = esforço.
PoseFrame exerciseFrame(
  Exercise exercise, {
  required double depth,
  double aspectRatio = 9 / 16,
  Duration timestamp = Duration.zero,
}) => switch (exercise) {
  Exercise.pushUp => pushUpFrame(
    depth: depth,
    aspectRatio: aspectRatio,
    timestamp: timestamp,
  ),
  Exercise.sitUp => sitUpFrame(
    depth: depth,
    aspectRatio: aspectRatio,
    timestamp: timestamp,
  ),
  Exercise.squat => squatFrame(
    depth: depth,
    aspectRatio: aspectRatio,
    timestamp: timestamp,
  ),
};

/// Pose de flexão vista de lado. [depth]: 0 = braço estendido, 1 = embaixo.
PoseFrame pushUpFrame({
  required double depth,
  double aspectRatio = 9 / 16,
  Duration timestamp = Duration.zero,
}) {
  // Medidas em fração da largura; y é convertido para fração da altura no fim.
  const floor = 0.0;
  const wrist = Point(0.27, floor);
  const ankle = Point(0.92, floor - 0.035);
  const upperArm = 0.125;
  const forearm = 0.125;
  const bodyLength = 0.66;

  // Distância ombro-pulso para o cotovelo ir de ~172 a ~52 graus.
  final elbowAngle = (172 - 120 * depth) * pi / 180;
  final reach = sqrt(
    upperArm * upperArm +
        forearm * forearm -
        2 * upperArm * forearm * cos(elbowAngle),
  );

  // Ombro: interseção dos círculos em torno do pulso e do tornozelo.
  final shoulder = _meet(wrist, reach, ankle, bodyLength);
  final elbow = _meet(shoulder, upperArm, wrist, forearm);
  Point<double> along(double t) => shoulder + (ankle - shoulder) * t;

  final hip = along(0.42);
  final knee = along(0.71);
  final nose = shoulder + const Point(-0.10, -0.035);

  return _sideView(aspectRatio, timestamp, {
    BodyPoint.nose: nose,
    BodyPoint.leftShoulder: shoulder,
    BodyPoint.leftElbow: elbow,
    BodyPoint.leftWrist: wrist,
    BodyPoint.leftHip: hip,
    BodyPoint.leftKnee: knee,
    BodyPoint.leftAnkle: ankle,
  });
}

/// Pose de abdominal com os joelhos dobrados e as mãos na cabeça.
/// [depth]: 0 = deitado, 1 = sentado.
PoseFrame sitUpFrame({
  required double depth,
  double aspectRatio = 9 / 16,
  Duration timestamp = Duration.zero,
}) {
  const thighAngle = 48 * pi / 180;
  const leg = 0.21;
  const hip = Point(0.5, -0.02);
  final knee = hip + Point(leg * cos(thighAngle), -leg * sin(thighAngle));
  final ankle = Point(knee.x + leg * cos(thighAngle), 0.0);

  // Ângulo do quadril: ~128 deitado, ~58 com depth 1.
  final torso = (4 + 69.6 * pow(max(0, depth), 1.7)) * pi / 180;
  final up = Point(-cos(torso), -sin(torso));
  final front = Point(sin(torso), -cos(torso));
  final shoulder = hip + up * 0.27;

  return _sideView(aspectRatio, timestamp, {
    BodyPoint.nose: shoulder + up * 0.1 + front * 0.03,
    BodyPoint.leftShoulder: shoulder,
    BodyPoint.leftElbow: shoulder + up * 0.03 + front * 0.11,
    BodyPoint.leftWrist: shoulder + up * 0.09 + front * 0.03,
    BodyPoint.leftHip: hip,
    BodyPoint.leftKnee: knee,
    BodyPoint.leftAnkle: ankle,
  });
}

/// Pose de agachamento com os braços à frente.
/// [depth]: 0 = em pé, 1 = coxas paralelas ao chão ou abaixo.
PoseFrame squatFrame({
  required double depth,
  double aspectRatio = 9 / 16,
  Duration timestamp = Duration.zero,
}) {
  // Com o quadro deitado, quem limita é a altura.
  final height = min(0.85, 0.66 / aspectRatio);
  // Ângulo do joelho: ~172 em pé, ~78 com depth 1.
  final bend = (8 + 93.6 * pow(max(0, depth), 1.225)) * pi / 180;
  Point<double> tilted(double angle, double length) =>
      Point(sin(angle), -cos(angle)) * (height * length);

  final reach = 0.35 + 1.1 * depth.clamp(0, 1);
  const ankle = Point(0.36, 0.0);
  final knee = ankle + tilted(bend * 0.35, 0.25);
  final hip = knee + tilted(-bend * 0.65, 0.25);
  final shoulder = hip + tilted(bend * 0.42, 0.3);
  final elbow = shoulder + tilted(pi - reach, 0.16);

  return _sideView(aspectRatio, timestamp, {
    BodyPoint.nose: shoulder + tilted(0.4, 0.13),
    BodyPoint.leftShoulder: shoulder,
    BodyPoint.leftElbow: elbow,
    BodyPoint.leftWrist: elbow + tilted(pi - reach - 0.15, 0.15),
    BodyPoint.leftHip: hip,
    BodyPoint.leftKnee: knee,
    BodyPoint.leftAnkle: ankle,
  });
}

/// Completa o lado direito, mais distante da câmera, e converte as medidas,
/// que vêm em fração da largura e a partir do chão.
PoseFrame _sideView(
  double aspectRatio,
  Duration timestamp,
  Map<BodyPoint, Point<double>> points,
) {
  const far = Point(0.012, -0.008);
  Keypoint kp(Point<double> p, double likelihood) =>
      Keypoint(p.x, 0.74 + p.y * aspectRatio, likelihood);

  return PoseFrame(
    aspectRatio: aspectRatio,
    timestamp: timestamp,
    points: {
      for (final MapEntry(:key, :value) in points.entries) ...{
        key: kp(value, 0.97),
        if (key != BodyPoint.nose)
          BodyPoint.values.byName(key.name.replaceFirst('left', 'right')): kp(
            value + far,
            0.7,
          ),
      },
    },
  );
}

/// Interseção de dois círculos, do lado de cima/direita da linha [a]-[b].
Point<double> _meet(Point<double> a, double ra, Point<double> b, double rb) {
  final d = a.distanceTo(b);
  final t = (ra * ra - rb * rb + d * d) / (2 * d);
  final h = sqrt(max(0, ra * ra - t * t));
  final ux = (b.x - a.x) / d, uy = (b.y - a.y) / d;
  return Point(a.x + ux * t + uy * h, a.y + uy * t - ux * h);
}
