import 'dart:math';

import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';

/// Um lado do corpo, em metros: x para a frente da pessoa, y para cima.
typedef Side = ({
  Point<double> shoulder,
  Point<double> elbow,
  Point<double> wrist,
  Point<double> hip,
  Point<double> knee,
  Point<double> ankle,
});

/// Proporções de uma pessoa. Só para simulação: não substitui vídeo real.
class Body {
  const Body(this.name, this.height, {this.thigh = 0.245, this.shin = 0.246});

  final String name;
  final double height;

  /// Frações da altura.
  final double thigh;
  final double shin;

  double get _thigh => thigh * height;
  double get _shin => shin * height;
  double get _torso => 0.29 * height;

  static const all = [
    Body('média', 1.72),
    Body('baixa', 1.50),
    Body('alta', 1.95),
    Body('coxa longa', 1.75, thigh: 0.275, shin: 0.225),
    Body('coxa curta', 1.75, thigh: 0.22, shin: 0.265),
  ];

  static Point<double> _go(Point<double> from, double degrees, double length) =>
      from + Point(cos(degrees * pi / 180), sin(degrees * pi / 180)) * length;

  /// Ângulos em graus a partir do chão: 0 = para a frente, 90 = para cima.
  Side pose({
    required Point<double> hip,
    required double torso,
    required double thigh,
    required double shin,
    double upperArm = -90,
    double forearm = -90,
  }) {
    final shoulder = _go(hip, torso, _torso);
    final elbow = _go(shoulder, upperArm, 0.17 * height);
    final knee = _go(hip, thigh, _thigh);
    return (
      shoulder: shoulder,
      elbow: elbow,
      wrist: _go(elbow, forearm, 0.15 * height),
      hip: hip,
      knee: knee,
      ankle: _go(knee, shin, _shin),
    );
  }

  /// Agachamento. [knee]: ângulo do joelho; [lean]: tronco à frente embaixo;
  /// [heel]: quanto o calcanhar sai do chão, em metros.
  Side squat(
    double depth, {
    double knee = 80,
    double lean = 35,
    double heel = 0,
  }) {
    final bend = 6 + (174 - knee) * depth;
    final shin = 90 - 0.38 * bend;
    final ankle = Point(0.0, 0.08 + heel * depth);
    final kneeAt = _go(ankle, shin, _shin);
    final hip = _go(kneeAt, shin + bend, _thigh);
    return pose(
      hip: hip,
      torso: 88 - lean * depth,
      thigh: shin + bend - 180,
      shin: shin - 180,
      upperArm: -80 + 70 * depth,
      forearm: -70 + 70 * depth,
    );
  }

  /// Abdominal. [thigh]: coxa em relação ao chão, maior com os pés perto.
  Side sitUp(
    double depth, {
    double thigh = 50,
    double low = 5,
    double high = 65,
    bool handsOnChest = false,
  }) {
    const hip = Point(0.0, 0.1);
    final kneeAt = _go(hip, thigh, _thigh);
    // O pé fica no chão, se a perna alcança.
    final drop = ((kneeAt.y - 0.08) / _shin).clamp(-1.0, 1.0);
    final torso = 180 - low - (high - low) * depth;
    return pose(
      hip: hip,
      torso: torso,
      thigh: thigh,
      shin: -asin(drop) * 180 / pi,
      upperArm: handsOnChest ? torso + 160 : torso - 60,
      forearm: handsOnChest ? torso + 20 : torso + 80,
    );
  }
}

/// Celular parado: altura e distância em metros, giros em graus.
class Phone {
  const Phone({
    this.roll = 0,
    this.height = 0.6,
    this.distance = 2.6,
    this.yaw = 0,
    this.landscape = false,
  });

  final double roll;
  final double height;
  final double distance;

  /// Quanto a pessoa está virada, fora do perfil exato.
  final double yaw;
  final bool landscape;

  /// [far] é a perna de trás, se fizer outro movimento.
  PoseFrame see(
    Side near,
    int ms, {
    Side? far,
    bool facesLeft = false,
    double farLikelihood = 0.4,
    double lookAt = 0.6,
    double noise = 0,
    Random? random,
  }) {
    final aspect = landscape ? 4 / 3 : 3 / 4;
    final angle = (facesLeft ? 180 - yaw : yaw) * pi / 180;
    final pitch = atan2(lookAt - height, distance);
    final tilt = roll * pi / 180;
    // O lado mais curto da imagem abre cerca de 56 graus.
    final focal = landscape ? 0.94 : 0.71;

    double shake() {
      if (random == null || noise == 0) return 0;
      final u = 1 - random.nextDouble();
      return noise * sqrt(-2 * log(u)) * cos(2 * pi * random.nextDouble());
    }

    Keypoint project(Point<double> p, double side, double likelihood) {
      final x = p.x * cos(angle);
      final z = distance + p.x * sin(angle) + side;
      final y = p.y - height;
      final depth = z * cos(pitch) + y * sin(pitch);
      final up = y * cos(pitch) - z * sin(pitch);
      final u = focal * x / depth, v = -focal * up / depth;
      return Keypoint(
        0.5 + (u * cos(tilt) - v * sin(tilt)) / aspect + shake() / aspect,
        0.5 + u * sin(tilt) + v * cos(tilt) + shake(),
        likelihood,
      );
    }

    final back = far ?? near;
    // Virada para a esquerda, a câmera vê o lado esquerdo do corpo.
    final names = facesLeft ? ('left', 'right') : ('right', 'left');
    return PoseFrame(
      aspectRatio: aspect,
      timestamp: Duration(milliseconds: ms),
      points: {
        BodyPoint.nose: project(near.shoulder + const Point(0, 0.2), 0, 0.9),
        for (final (name, body, side, seen) in [
          (names.$1, near, -0.12, 0.95),
          (names.$2, back, 0.12, farLikelihood),
        ])
          for (final (joint, point) in [
            ('Shoulder', body.shoulder),
            ('Elbow', body.elbow),
            ('Wrist', body.wrist),
            ('Hip', body.hip),
            ('Knee', body.knee),
            ('Ankle', body.ankle),
          ])
            BodyPoint.values.byName('$name$joint'): project(point, side, seen),
      },
    );
  }
}

/// Repetições contadas em [reps] ciclos de [seconds], com pausa no início e no
/// fim. [frame] recebe o instante e a profundidade, de 0 a 1.
int countReps(
  Exercise exercise,
  PoseFrame Function(int ms, double depth) frame, {
  int reps = 5,
  double seconds = 2.4,
  double fps = 20,
}) {
  final analyzer = ExerciseAnalyzer(exercise);
  final total = 600 + reps * seconds * 1000 + 600;
  for (var i = 0; i * 1000 / fps <= total; i++) {
    final ms = (i * 1000 / fps).round();
    final t = (ms - 600) / (seconds * 1000);
    final depth = t <= 0 || t >= reps ? 0.0 : (1 - cos(2 * pi * t)) / 2;
    analyzer.analyze(frame(ms, depth));
  }
  return analyzer.counter.reps;
}
