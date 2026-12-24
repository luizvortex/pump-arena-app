import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';

typedef _Spot = ({double x, double y, double z});

/// Corpo em flexão, em metros. x: comprimento; y: altura; z: largura.
/// [flare]: quanto o cotovelo abre para o lado, em graus. [allFours]: de quatro,
/// com o quadril parado em cima dos joelhos.
Map<String, _Spot> _body(
  double elbowAngle,
  double flare, {
  bool allFours = false,
}) {
  const upper = 0.30, fore = 0.27, length = 1.40, half = 0.19;
  const ankle = (x: 1.36, y: 0.08);
  final reach = sqrt(
    upper * upper + fore * fore - 2 * upper * fore * cos(elbowAngle * pi / 180),
  );
  // A mão está na origem; o ombro, onde braço e corpo se encontram.
  final d = sqrt(ankle.x * ankle.x + ankle.y * ankle.y);
  final t = (reach * reach - length * length + d * d) / (2 * d);
  final h = sqrt(max(0, reach * reach - t * t));
  final sx = (ankle.x * t - ankle.y * h) / d;
  final sy = (ankle.y * t + ankle.x * h) / d;
  // O cotovelo gira em volta da linha ombro-mão.
  final a = (upper * upper - fore * fore + reach * reach) / (2 * reach);
  final r = sqrt(max(0, upper * upper - a * a));
  final open = flare * pi / 180;

  _Spot on(double k, double z) =>
      (x: sx + (ankle.x - sx) * k, y: sy + (ankle.y - sy) * k, z: z);
  return {
    'nose': (x: sx - 0.2, y: sy + 0.02, z: 0),
    for (final (name, side) in [('left', 1.0), ('right', -1.0)]) ...{
      '${name}Shoulder': (x: sx, y: sy, z: side * half),
      '${name}Elbow': (
        x: sx - sx / reach * a + sy / reach * r * cos(open),
        y: sy - sy / reach * a - sx / reach * r * cos(open),
        z: side * (half + r * sin(open)),
      ),
      '${name}Wrist': (x: 0, y: 0, z: side * (half + 0.03)),
      '${name}Hip': allFours
          ? (x: 0.52, y: 0.50, z: side * 0.12)
          : on(0.38, side * 0.12),
      '${name}Knee': allFours
          ? (x: 0.52, y: 0.06, z: side * 0.10)
          : on(0.70, side * 0.10),
      '${name}Ankle': on(1, side * 0.10),
    },
  };
}

/// Dez flexões vistas por uma câmera em pé. [turn]: 0 = bem de lado; vira para
/// [thenTurn] na metade. [change] mexe nos pontos já projetados.
int _count({
  double turn = 0,
  double? thenTurn,
  bool allFours = false,
  Keypoint Function(BodyPoint, Keypoint, double seconds)? change,
  double flare = 30,
  double bottom = 80,
  double top = 168,
  double tremor = 0.004,
  int fps = 15,
  double seconds = 2,
  double cameraHeight = 0.35,
}) {
  const aspect = 9 / 16, distance = 2.4, zoom = 1.0, reps = 10;
  final analyzer = ExerciseAnalyzer(Exercise.pushUp);
  final random = Random(7);
  double shake() =>
      tremor *
      sqrt(-2 * log(1 - random.nextDouble())) *
      cos(2 * pi * random.nextDouble());

  for (var i = 0; i / fps <= reps * seconds + 1; i++) {
    final time = i / fps;
    final now = time < reps * seconds / 2 ? turn : thenTurn ?? turn;
    final angle = now * pi / 180;
    final depth = time > reps * seconds
        ? 0.0
        : (1 - cos(2 * pi * time / seconds)) / 2;
    final body = _body(top - (top - bottom) * depth, flare, allFours: allFours);
    analyzer.analyze(
      PoseFrame(
        aspectRatio: aspect,
        timestamp: Duration(milliseconds: (time * 1000).round()),
        points: {
          for (final point in BodyPoint.values)
            point: () {
              final spot = body[point.name]!;
              final x = spot.x - 0.62;
              final scale =
                  zoom / (distance + x * sin(angle) - spot.z * cos(angle));
              final seen = Keypoint(
                0.5 + scale * (x * cos(angle) + spot.z * sin(angle)) + shake(),
                0.5 -
                    scale * (spot.y - cameraHeight) * aspect +
                    shake() * aspect,
                point.name.startsWith('right') ? 0.7 : 0.95,
              );
              return change?.call(point, seen, time) ?? seen;
            }(),
        },
      ),
    );
  }
  return analyzer.counter.reps;
}

void main() {
  test('conta com o celular torto e o cotovelo aberto', () {
    for (final turn in [-45.0, -30.0, 0.0, 30.0, 50.0]) {
      for (final flare in [0.0, 30.0, 45.0, 60.0]) {
        expect(
          _count(turn: turn, flare: flare),
          10,
          reason: 'giro $turn, cotovelo $flare',
        );
      }
    }
  });

  test('não conta meia flexão em nenhuma dessas posições', () {
    for (final turn in [-45.0, -30.0, 0.0, 30.0, 50.0]) {
      for (final flare in [0.0, 30.0, 45.0, 60.0]) {
        expect(
          _count(turn: turn, flare: flare, bottom: 112),
          0,
          reason: 'giro $turn, cotovelo $flare',
        );
      }
    }
  });

  test('conta de frente e em qualquer giro, e não conta meia flexão', () {
    for (final turn in [60.0, 70.0, 80.0, 90.0, 100.0]) {
      for (final flare in [0.0, 30.0, 60.0]) {
        final where = 'giro $turn, cotovelo $flare';
        expect(
          _count(turn: turn, flare: flare),
          10,
          reason: where,
        );
        expect(
          _count(turn: turn, flare: flare, bottom: 112),
          0,
          reason: where,
        );
      }
    }
  });

  test('de frente, dobrar os braços em pé não conta', () {
    final analyzer = ExerciseAnalyzer(Exercise.pushUp);
    for (var ms = 0; ms <= 20000; ms += 60) {
      // As mãos sobem do quadril ao ombro, como em uma rosca.
      final lift = (1 - cos(2 * pi * ms / 2000)) / 2;
      Keypoint at(double x, double y) => Keypoint(x, y, 0.95);
      analyzer.analyze(
        PoseFrame(
          aspectRatio: 9 / 16,
          timestamp: Duration(milliseconds: ms),
          points: {
            BodyPoint.nose: at(0.5, 0.18),
            for (final (side, x) in [('left', 1), ('right', -1)]) ...{
              BodyPoint.values.byName('${side}Shoulder'): at(
                0.5 + x * 0.14,
                0.28,
              ),
              BodyPoint.values.byName('${side}Elbow'): at(0.5 + x * 0.17, 0.40),
              BodyPoint.values.byName('${side}Wrist'): at(
                0.5 + x * 0.17,
                0.52 - 0.22 * lift,
              ),
              BodyPoint.values.byName('${side}Hip'): at(0.5 + x * 0.09, 0.52),
              BodyPoint.values.byName('${side}Knee'): at(0.5 + x * 0.09, 0.70),
              BodyPoint.values.byName('${side}Ankle'): at(0.5 + x * 0.09, 0.88),
            },
          },
        ),
      );
    }
    expect(analyzer.counter.reps, 0);
  });

  test('conta em celular lento, até em ritmo rápido', () {
    for (final fps in [5, 7, 10, 15, 30]) {
      for (final seconds in [0.8, 1.2, 2.0]) {
        expect(
          _count(fps: fps, seconds: seconds),
          10,
          reason: '$fps imagens por segundo, repetição de $seconds s',
        );
      }
    }
  });

  test('conta com tremor, câmera alta e braço que não trava', () {
    expect(_count(tremor: 0.01), 10);
    expect(_count(cameraHeight: 0.05), 10);
    expect(_count(cameraHeight: 1.2), 10);
    expect(_count(top: 156), 10);
    expect(_count(bottom: 90), 10);
  });

  test('conta quem vira de lado para frente, ou o contrário, sem parar', () {
    for (final (from, to) in [
      (0.0, 90.0),
      (90.0, 0.0),
      (45.0, 80.0),
      (75.0, 30.0),
    ]) {
      expect(
        _count(turn: from, thenTurn: to),
        10,
        reason: 'de $from a $to',
      );
    }
  });

  test('de quatro, dobrar os braços não conta, nem de frente', () {
    for (final turn in [0.0, 30.0, 45.0, 60.0, 75.0, 90.0]) {
      expect(_count(turn: turn, allFours: true), 0, reason: 'giro $turn');
    }
  });

  test('de frente, conta com uma das mãos fora do quadro', () {
    for (final hand in [BodyPoint.leftWrist, BodyPoint.rightWrist]) {
      final reps = _count(
        turn: 90,
        change: (p, k, _) => p == hand ? Keypoint(k.x, k.y, 0.1) : k,
      );
      expect(reps, 10, reason: '$hand');
    }
  });

  test('de frente, joelho encoberto e chutado longe não perde a contagem', () {
    final reps = _count(
      turn: 90,
      change: (p, k, seconds) => p.name.endsWith('Knee')
          ? Keypoint(k.x, seconds > 3 ? 0.95 : k.y, 0.2)
          : k,
    );
    expect(reps, 10);
  });

  test('ficar em prancha não conta', () {
    expect(_count(bottom: 165, tremor: 0.01), 0);
  });
}
