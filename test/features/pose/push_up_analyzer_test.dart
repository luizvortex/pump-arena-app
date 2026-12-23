import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_geometry.dart';
import 'package:pump_arena/features/pose/domain/push_up_analyzer.dart';

/// [seconds] de flexões a 20 quadros por segundo, uma a cada 2 s.
Iterable<PoseFrame> session(
  double seconds, {
  double aspectRatio = 9 / 16,
  double maxDepth = 1,
  PoseFrame Function(PoseFrame)? change,
}) sync* {
  for (var ms = 0; ms <= seconds * 1000; ms += 50) {
    final frame = pushUpFrame(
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

int count(Iterable<PoseFrame> frames) {
  final analyzer = PushUpAnalyzer();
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
      PushUpAnalyzer().analyze(frames.first).status,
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
}
