import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_geometry.dart';

/// [seconds] de [exercise] a 20 quadros por segundo, uma a cada 2 s.
Iterable<PoseFrame> session(
  double seconds, {
  Exercise exercise = Exercise.pushUp,
  double aspectRatio = 9 / 16,
  double maxDepth = 1,
  PoseFrame Function(PoseFrame)? change,
}) sync* {
  for (var ms = 0; ms <= seconds * 1000; ms += 50) {
    final frame = exerciseFrame(
      exercise,
      depth: maxDepth * (1 - cos(pi * ms / 1000)) / 2,
      aspectRatio: aspectRatio,
      timestamp: Duration(milliseconds: ms),
    );
    yield change?.call(frame) ?? frame;
  }
}

PoseFrame withPoints(PoseFrame f, Map<BodyPoint, Keypoint> points) => PoseFrame(
  points: points,
  aspectRatio: f.aspectRatio,
  timestamp: f.timestamp,
);

int count(Iterable<PoseFrame> frames, [Exercise exercise = Exercise.pushUp]) {
  final analyzer = ExerciseAnalyzer(exercise);
  frames.forEach(analyzer.analyze);
  return analyzer.counter.reps;
}

void main() {
  test('ângulo reto continua reto em imagem não quadrada', () {
    // Em pixels de uma imagem 200x100: (100,50), (100,0) e (150,50).
    expect(
      angleAt(
        const Keypoint(0.5, 0, 1),
        const Keypoint(0.5, 0.5, 1),
        const Keypoint(0.75, 0.5, 1),
        2,
      ),
      closeTo(90, 0.001),
    );
    // Diagonal de 45 graus em pixels.
    expect(
      angleAt(
        const Keypoint(0.75, 0, 1),
        const Keypoint(0.5, 0.5, 1),
        const Keypoint(0.75, 0.5, 1),
        2,
      ),
      closeTo(45, 0.001),
    );
  });

  test('conta 5 flexões com o celular em pé ou deitado', () {
    expect(count(session(10.3)), 5);
    expect(count(session(10.3, aspectRatio: 16 / 9)), 5);
  });

  test('conta com tremor nos pontos', () {
    final random = Random(7);
    double noise() => (random.nextDouble() - 0.5) * 0.008;
    final frames = session(
      10.3,
      change: (f) => withPoints(f, {
        for (final MapEntry(:key, :value) in f.points.entries)
          key: Keypoint(value.x + noise(), value.y + noise(), value.likelihood),
      }),
    );
    expect(count(frames), 5);
  });

  group('se ajeitando para começar', () {
    test('mexer as mãos dobrando os braços não conta', () {
      final frames = session(
        10,
        change: (f) {
          // A cada dobra as mãos vão para outro lugar, e o corpo vai junto.
          final step = sin(pi * f.timestamp.inMilliseconds / 1000) * 0.09;
          return withPoints(f, {
            for (final MapEntry(:key, :value) in f.points.entries)
              key: Keypoint(value.x + step, value.y, value.likelihood),
          });
        },
      );
      expect(count(frames), 0);
    });

    test('de quatro no chão não conta', () {
      final frames = session(
        10,
        change: (f) => withPoints(f, {
          ...f.points,
          for (final side in ['left', 'right'])
            BodyPoint.values.byName('${side}Knee'): () {
              final hip = f.points[BodyPoint.values.byName('${side}Hip')]!;
              return Keypoint(hip.x, 0.74, hip.likelihood);
            }(),
        }),
      );
      expect(count(frames), 0);
    });

    test('pousar os joelhos com os braços dobrados cancela', () {
      final frames = session(
        10.3,
        change: (f) {
          final phase = f.timestamp.inMilliseconds % 2000;
          if (phase < 850 || phase > 1450) return f;
          return withPoints(f, {
            ...f.points,
            for (final side in ['left', 'right'])
              BodyPoint.values.byName('${side}Knee'): () {
                final hip = f.points[BodyPoint.values.byName('${side}Hip')]!;
                return Keypoint(hip.x, hip.y + 0.15, hip.likelihood);
              }(),
          });
        },
      );
      expect(count(frames), 0);
    });

    test('levar a mão ao rosto depressa, em prancha, não conta', () {
      final frames = session(
        10,
        maxDepth: 0,
        change: (f) {
          if (f.timestamp.inMilliseconds % 1000 < 800) return f;
          final nose = f.points[BodyPoint.nose]!;
          return withPoints(f, {
            ...f.points,
            for (final side in ['left', 'right'])
              BodyPoint.values.byName('${side}Wrist'): nose,
          });
        },
      );
      expect(count(frames), 0);
    });

    test('a primeira flexão depois de firmar as mãos conta', () {
      final frames = session(
        10.3,
        change: (f) {
          final ms = f.timestamp.inMilliseconds;
          final step = ms < 2000 ? sin(pi * ms / 1000) * 0.09 : 0.0;
          return withPoints(f, {
            for (final MapEntry(:key, :value) in f.points.entries)
              key: Keypoint(value.x + step, value.y, value.likelihood),
          });
        },
      );
      expect(count(frames), 4);
    });
  });

  test('cotovelo fora do lugar em imagens soltas não perde a contagem', () {
    var i = 0;
    final frames = session(
      20.3,
      change: (f) {
        if (i++ % 25 > 1) return f;
        final elbow = f.points[BodyPoint.leftElbow]!;
        return withPoints(f, {
          ...f.points,
          BodyPoint.leftElbow: Keypoint(elbow.x + 0.2, elbow.y, 0.9),
        });
      },
    );
    expect(count(frames), 10);
  });

  test('não conta meia flexão', () {
    expect(count(session(10, maxDepth: 0.6)), 0);
  });

  test('não conta quem dobra o braço em pé', () {
    // Gira a pose 90 graus: tronco na vertical.
    final frames = session(
      10,
      aspectRatio: 1,
      change: (f) => withPoints(f, {
        for (final MapEntry(:key, :value) in f.points.entries)
          key: Keypoint(value.y, value.x, value.likelihood),
      }),
    );
    expect(count(frames), 0);
    expect(
      ExerciseAnalyzer(Exercise.pushUp).analyze(frames.first).status,
      PoseStatus.notInPosition,
    );
  });

  test('usa o braço direito quando o esquerdo está encoberto', () {
    final frames = session(
      10.3,
      change: (f) => withPoints(f, {
        for (final MapEntry(:key, :value) in f.points.entries)
          key: key.name.startsWith('left')
              ? Keypoint(value.x, value.y, 0.2)
              : value,
      }),
    );
    expect(count(frames), 5);
  });

  test('falha curta não perde a repetição; longa cancela', () {
    Iterable<PoseFrame> gap(int from, int to) => session(
      2.3,
      change: (f) {
        final ms = f.timestamp.inMilliseconds;
        return ms >= from && ms < to ? withPoints(f, const {}) : f;
      },
    );
    expect(count(gap(1200, 1500)), 1);
    expect(count(gap(300, 1900)), 0);
  });

  group('abdominal', () {
    const sitUp = Exercise.sitUp;

    test('conta 5 com o celular em pé ou deitado', () {
      expect(count(session(10.3, exercise: sitUp), sitUp), 5);
      expect(
        count(session(10.3, exercise: sitUp, aspectRatio: 16 / 9), sitUp),
        5,
      );
    });

    test('conta com tremor nos pontos', () {
      final random = Random(7);
      double noise() => (random.nextDouble() - 0.5) * 0.008;
      final frames = session(
        10.3,
        exercise: sitUp,
        change: (f) => withPoints(f, {
          for (final MapEntry(:key, :value) in f.points.entries)
            key: Keypoint(
              value.x + noise(),
              value.y + noise(),
              value.likelihood,
            ),
        }),
      );
      expect(count(frames, sitUp), 5);
    });

    test('não conta quem só ergue um pouco o tronco', () {
      expect(count(session(10, exercise: sitUp, maxDepth: 0.6), sitUp), 0);
    });

    test('não conta quem levanta o joelho em pé', () {
      PoseFrame standing(int ms) {
        // Coxa de 0 (reta) a 110 graus para a frente.
        final lift = 110 * pi / 180 * (1 - cos(pi * ms / 1000)) / 2;
        const hip = Keypoint(0.5, 0.5, 1);
        return PoseFrame(
          aspectRatio: 1,
          timestamp: Duration(milliseconds: ms),
          points: {
            BodyPoint.leftShoulder: const Keypoint(0.5, 0.2, 1),
            BodyPoint.leftHip: hip,
            BodyPoint.leftKnee: Keypoint(
              hip.x + 0.2 * sin(lift),
              hip.y + 0.2 * cos(lift),
              1,
            ),
          },
        );
      }

      expect(
        count([for (var ms = 0; ms <= 10000; ms += 50) standing(ms)], sitUp),
        0,
      );
      expect(
        ExerciseAnalyzer(sitUp).analyze(standing(0)).status,
        PoseStatus.notInPosition,
      );
    });

    test('um exercício não conta como o outro', () {
      expect(count(session(10.3), sitUp), 0);
      expect(count(session(10.3, exercise: sitUp)), 0);
    });
  });

  group('agachamento', () {
    const squat = Exercise.squat;

    test('conta 5 com o celular em pé ou deitado', () {
      expect(count(session(10.3, exercise: squat), squat), 5);
      expect(
        count(session(10.3, exercise: squat, aspectRatio: 16 / 9), squat),
        5,
      );
    });

    test('conta com tremor nos pontos', () {
      final random = Random(7);
      double noise() => (random.nextDouble() - 0.5) * 0.008;
      final frames = session(
        10.3,
        exercise: squat,
        change: (f) => withPoints(f, {
          for (final MapEntry(:key, :value) in f.points.entries)
            key: Keypoint(
              value.x + noise(),
              value.y + noise(),
              value.likelihood,
            ),
        }),
      );
      expect(count(frames, squat), 5);
    });

    test('não conta quem desce pouco', () {
      expect(count(session(10, exercise: squat, maxDepth: 0.6), squat), 0);
    });

    test('não conta quem levanta só um joelho', () {
      final frames = session(
        10.3,
        exercise: squat,
        change: (f) {
          final still = squatFrame(depth: 0, aspectRatio: f.aspectRatio);
          return withPoints(f, {
            ...f.points,
            for (final p in const [
              BodyPoint.rightHip,
              BodyPoint.rightKnee,
              BodyPoint.rightAnkle,
            ])
              p: still.points[p]!,
          });
        },
      );
      expect(count(frames, squat), 0);
    });

    test('um exercício não conta como o outro', () {
      for (final done in Exercise.values) {
        for (final wanted in Exercise.values) {
          expect(
            count(session(10.3, exercise: done), wanted),
            done == wanted ? 5 : 0,
            reason: '$done contado como $wanted',
          );
        }
      }
    });
  });
}
