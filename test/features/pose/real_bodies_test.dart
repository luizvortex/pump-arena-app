import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';

import 'body_model.dart';

const phones = [
  Phone(),
  Phone(roll: 15, height: 0.05),
  Phone(roll: -15, height: 0.05),
  Phone(roll: 15, height: 1.3, landscape: true, distance: 3.2),
  Phone(roll: -15, height: 0.6, landscape: true, distance: 3.2),
  Phone(yaw: 25, height: 1.3),
];

/// Quadros por segundo e duração da repetição.
const rhythms = [
  (5.0, 2.4),
  (10.0, 1.4),
  (20.0, 2.4),
  (30.0, 1.2),
  (30.0, 6.0),
];

/// Conta [move] em todas as câmeras, ritmos e corpos, dos dois lados.
///
/// Em 5 imagens por segundo o tremor de uma só pode custar uma repetição: ali
/// uma das cinco pode faltar, desde que raro.
void expectReps(
  Exercise exercise,
  int expected,
  Side Function(Body body, double depth) move, {
  Side Function(Body body)? far,
  double farLikelihood = 0.4,
  double noise = 0.004,
  PoseFrame Function(PoseFrame frame, int ms)? change,
}) {
  final random = Random(3);
  var missed = 0, total = 0;
  for (final body in Body.all) {
    for (final (i, phone) in phones.indexed) {
      for (final (fps, seconds) in rhythms) {
        for (final facesLeft in [false, true]) {
          final reps = countReps(exercise, fps: fps, seconds: seconds, (ms, d) {
            final frame = phone.see(
              move(body, d),
              ms,
              far: far?.call(body),
              facesLeft: facesLeft,
              farLikelihood: farLikelihood,
              lookAt: exercise == Exercise.squat ? 0.8 : 0.3,
              noise: noise,
              random: random,
            );
            return change?.call(frame, ms) ?? frame;
          });
          total += expected;
          missed += expected - reps;
          expect(
            reps,
            fps > 5 || expected == 0
                ? expected
                : inInclusiveRange(expected - 1, expected),
            reason:
                '${body.name}, câmera $i, $fps imagens/s, $seconds s, '
                'esquerda: $facesLeft',
          );
        }
      }
    }
  }
  expect(missed, lessThanOrEqualTo(total * 0.01));
}

/// Um piscar sem ver [joint], ou com ele fora do lugar, a cada 700 ms.
PoseFrame Function(PoseFrame, int) blink(String joint, {double jump = 0}) =>
    (frame, ms) => ms % 700 > 120
    ? frame
    : PoseFrame(
        aspectRatio: frame.aspectRatio,
        timestamp: frame.timestamp,
        points: {
          for (final MapEntry(:key, :value) in frame.points.entries)
            key: key.name.endsWith(joint)
                ? Keypoint(value.x, value.y + jump, jump == 0 ? 0.2 : 0.9)
                : value,
        },
      );

void main() {
  group('repetição boa conta em qualquer corpo e câmera', () {
    test('agachamento raso, fundo, inclinado e com calcanhar erguido', () {
      for (final (knee, lean, heel) in const [
        (82.0, 30.0, 0.0),
        (50.0, 40.0, 0.0),
        (75.0, 40.0, 0.08),
      ]) {
        expectReps(
          Exercise.squat,
          5,
          (b, d) => b.squat(d, knee: knee, lean: lean, heel: heel),
        );
      }
    });

    test('abdominal com os pés longe e perto do quadril', () {
      // com o pé quase encostado no quadril.
      for (final thigh in [30.0, 40.0, 50.0, 60.0, 65.0, 70.0]) {
        for (final chest in [false, true]) {
          expectReps(
            Exercise.sitUp,
            5,
            (b, d) => b.sitUp(
              d,
              thigh: thigh,
              high: thigh < 35 ? 85 : 70,
              handsOnChest: chest,
            ),
          );
        }
      }
    });

    test('quadril ou tornozelo some ou pula por um instante', () {
      for (final joint in ['Hip', 'Ankle']) {
        expectReps(
          Exercise.squat,
          5,
          (b, d) => b.squat(d, knee: 65),
          change: blink(joint),
        );
      }
      for (final thigh in [50.0, 68.0]) {
        expectReps(
          Exercise.sitUp,
          5,
          (b, d) => b.sitUp(d, thigh: thigh, high: 75),
          change: blink('Hip'),
        );
      }
    });

    test('ajeitar os pés entre as repetições não trava o abdominal', () {
      expect(
        countReps(
          Exercise.sitUp,
          (ms, d) => const Phone().see(
            const Body(
              'média',
              1.72,
            ).sitUp(d, thigh: ms < 5400 ? 35 : 70, high: 80),
            ms,
            lookAt: 0.3,
          ),
          reps: 6,
        ),
        6,
      );
    });
  });

  group('outro movimento não conta', () {
    test('sentado, só esticar e dobrar as pernas', () {
      // Na cadeira; no chão, encostado; em um banco alto, meio em pé.
      expectReps(
        Exercise.squat,
        0,
        (b, d) => b.pose(
          hip: const Point(0, 0.5),
          torso: 90,
          thigh: 0,
          shin: -90 * (1 - d),
        ),
      );
      expectReps(
        Exercise.squat,
        0,
        (b, d) => b.pose(
          hip: const Point(0, 0.1),
          torso: 120,
          thigh: 60 * d,
          shin: -60 * d,
        ),
      );
      expectReps(
        Exercise.squat,
        0,
        (b, d) => b.pose(
          hip: const Point(0, 0.8),
          torso: 90,
          thigh: -50,
          shin: -50 - 90 * d,
        ),
      );
    });

    test('levantar um joelho ou o calcanhar com a outra perna mal vista', () {
      Side standing(Body b) => b.squat(0);
      expectReps(
        Exercise.squat,
        0,
        (b, d) => b.pose(
          hip: standing(b).hip,
          torso: 88,
          thigh: -90 + 95 * d,
          shin: -90,
        ),
        far: standing,
        farLikelihood: 0.45,
      );
      expectReps(
        Exercise.squat,
        0,
        (b, d) => b.pose(
          hip: standing(b).hip,
          torso: 88,
          thigh: -90,
          shin: -90 - 110 * d,
        ),
        far: standing,
        farLikelihood: 0.45,
      );
    });

    test('deitado, só puxar os joelhos', () {
      expectReps(
        Exercise.sitUp,
        0,
        (b, d) => b.pose(
          hip: const Point(0, 0.1),
          torso: 175,
          thigh: 45 + 75 * d,
          shin: -48 + 60 * d,
        ),
      );
    });

    test('em pé ou ajoelhado, dobrar o corpo para a frente', () {
      for (final kneeling in [false, true]) {
        expectReps(
          Exercise.sitUp,
          0,
          (b, d) => b.pose(
            hip: Point(0, kneeling ? 0.5 : 0.92),
            torso: 90 - 120 * d,
            thigh: -90,
            shin: kneeling ? 180 : -90,
          ),
        );
      }
    });
  });
}
