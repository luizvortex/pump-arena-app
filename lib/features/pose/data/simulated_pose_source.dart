import 'dart:async';
import 'dart:math';

import '../domain/pose_frame.dart';
import '../domain/pose_source.dart';

/// Atleta virtual fazendo flexões de lado. Permite ver e testar o treino sem
/// câmera (navegador, emulador).
class SimulatedPoseSource implements PoseSource {
  SimulatedPoseSource({this.aspectRatio = 2 / 3, this.isResting});

  static const _interval = Duration(milliseconds: 50);
  static const _repSeconds = 2.4;

  /// Começa rasa e vai aprofundando, para mostrar a zona de poder e o fogo.
  static const _depths = [0.88, 0.95, 0.98, 1.0, 1.03, 1.06];

  final double aspectRatio;

  /// Instantes, em segundos, em que o atleta fica parado em cima.
  final bool Function(double seconds)? isResting;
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
        pushUpFrame(depth: depth, aspectRatio: aspectRatio, timestamp: t),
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

  // Distância ombro-pulso para o cotovelo ir de ~172 a ~72 graus.
  final elbowAngle = (172 - 100 * depth) * pi / 180;
  final reach = sqrt(
    upperArm * upperArm +
        forearm * forearm -
        2 * upperArm * forearm * cos(elbowAngle),
  );

  // Ombro: interseção dos círculos em torno do pulso e do tornozelo.
  final shoulder = _meet(wrist, reach, ankle, bodyLength);
  final elbow = _meet(shoulder, upperArm, wrist, forearm);
  Point<double> along(double t) => shoulder + (ankle - shoulder) * t;

  Keypoint kp(Point<double> p, [double likelihood = 0.97]) =>
      Keypoint(p.x, 0.74 + p.y * aspectRatio, likelihood);

  final hip = along(0.42);
  final knee = along(0.71);
  final nose = shoulder + const Point(-0.10, -0.035);
  const far = Point(0.012, -0.008); // lado mais distante da câmera

  return PoseFrame(
    aspectRatio: aspectRatio,
    timestamp: timestamp,
    points: {
      BodyPoint.nose: kp(nose),
      BodyPoint.leftShoulder: kp(shoulder),
      BodyPoint.leftElbow: kp(elbow),
      BodyPoint.leftWrist: kp(wrist),
      BodyPoint.leftHip: kp(hip),
      BodyPoint.leftKnee: kp(knee),
      BodyPoint.leftAnkle: kp(ankle),
      BodyPoint.rightShoulder: kp(shoulder + far, 0.7),
      BodyPoint.rightElbow: kp(elbow + far, 0.7),
      BodyPoint.rightWrist: kp(wrist + far, 0.7),
      BodyPoint.rightHip: kp(hip + far, 0.7),
      BodyPoint.rightKnee: kp(knee + far, 0.7),
      BodyPoint.rightAnkle: kp(ankle + far, 0.7),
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
