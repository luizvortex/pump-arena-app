import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:pump_arena/features/pose/data/camera_pose_source.dart';
import 'package:pump_arena/features/pose/data/latest_only.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_source.dart';
import 'package:pump_arena/features/pose/presentation/cubit/workout_cubit.dart';

/// As imagens são enviadas à mão pelo teste.
class _ManualSource implements PoseSource {
  final controller = StreamController<PoseFrame>.broadcast(sync: true);
  bool failOnStop = false;
  int starts = 0;

  @override
  Stream<PoseFrame> get frames => controller.stream;

  @override
  Future<void> start() async => starts++;

  @override
  Future<void> stop() async {
    if (failOnStop) throw StateError('câmera presa');
  }

  @override
  Future<void> dispose() => controller.close();

  /// Uma flexão de dois segundos a partir de [from].
  void pushUp(Duration from, {double aspectRatio = 9 / 16}) {
    const depths = [0, 0, 0, 0, 0.3, 0.7, 1, 1, 0.7, 0.3, 0, 0, 0];
    for (final (i, depth) in depths.indexed) {
      controller.add(
        pushUpFrame(
          depth: depth.toDouble(),
          aspectRatio: aspectRatio,
          timestamp: from + const Duration(milliseconds: 150) * i,
        ),
      );
    }
  }
}

void main() {
  group('uma imagem por vez', () {
    test('ao terminar, analisa na hora a mais nova que chegou', () async {
      final done = <int>[];
      final gates = [for (var i = 0; i < 4; i++) Completer<void>()];
      final queue = LatestOnly<int>((i) async {
        await gates[i].future;
        done.add(i);
      });
      expect(queue.add(0), isTrue);
      expect(queue.add(1), isTrue);
      expect(queue.add(2), isFalse, reason: 'a 1 perdeu o lugar');
      gates[0].complete();
      gates[2].complete();
      await pumpEventQueue();
      expect(done, [0, 2]);

      expect(queue.add(3), isTrue);
      gates[3].complete();
      await pumpEventQueue();
      expect(done, [0, 2, 3]);
    });

    test('um erro não para as seguintes', () async {
      final done = <int>[];
      final queue = LatestOnly<int>((i) async {
        if (i == 0) throw StateError('imagem ruim');
        done.add(i);
      });
      queue
        ..add(0)
        ..add(1);
      await pumpEventQueue();
      queue.add(2);
      await pumpEventQueue();
      expect(done, [1, 2]);
    });

    test('fechar espera a atual e descarta a que aguardava', () async {
      final gate = Completer<void>();
      final done = <int>[];
      final queue = LatestOnly<int>((i) async {
        await gate.future;
        done.add(i);
      });
      queue
        ..add(0)
        ..add(1);
      var closed = false;
      unawaited(queue.close().then((_) => closed = true));
      await pumpEventQueue();
      expect(closed, isFalse);
      gate.complete();
      await pumpEventQueue();
      expect(closed, isTrue);
      expect(done, [0]);
    });
  });

  test('aviso de posição atrasado não deita a imagem', () {
    const portrait = Size(1080, 2340);
    const landscape = Size(2340, 1080);
    DeviceOrientation settled(DeviceOrientation reported, Size view) =>
        CameraPoseSource.settledOrientation(reported, view);

    for (final o in [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]) {
      expect(settled(o, portrait), o);
      expect(settled(o, landscape), DeviceOrientation.landscapeLeft);
      expect(settled(o, Size.zero), o);
    }
    for (final o in [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]) {
      expect(settled(o, landscape), o);
      expect(settled(o, portrait), DeviceOrientation.portraitUp);
    }
  });

  group('imagem em pé', () {
    // Buffer do sensor de 720x480, como chega do Android.
    const image = Size(720, 480);
    // Sensor a 270 graus e tela a 0, 90, 180 e 270: os valores da
    // documentação do ML Kit para a câmera frontal.
    const front = {0: 270, 1: 0, 2: 90, 3: 180};
    const back = {0: 90, 1: 0, 2: 270, 3: 180};

    /// Onde o ML Kit põe, já girado, o ponto [p] do sensor.
    Offset rotated(Offset p, int degrees) => switch (degrees) {
      90 => Offset(image.height - p.dy, p.dx),
      180 => Offset(image.width - p.dx, image.height - p.dy),
      270 => Offset(p.dy, image.width - p.dx),
      _ => p,
    };

    for (final turns in [0, 1, 2, 3]) {
      test('tela girada $turns quartos de volta', () {
        final rotation = CameraPoseSource.imageRotation(
          sensor: 270,
          turns: turns,
          front: true,
        );
        expect(rotation.rawValue, front[turns]);
        expect(
          CameraPoseSource.imageRotation(
            sensor: 90,
            turns: turns,
            front: false,
          ).rawValue,
          back[turns],
        );

        // Cabeça acima e mão esquerda da pessoa à direita da foto sem espelho.
        final landscape = turns.isOdd;
        final upright = landscape ? image : image.flipped;
        Offset sensorAt(double x, double y) {
          final target = Offset(x * upright.width, y * upright.height);
          // O giro inverso leva da imagem em pé ao sensor.
          return switch (rotation.rawValue) {
            90 => Offset(target.dy, image.height - target.dx),
            180 => Offset(image.width - target.dx, image.height - target.dy),
            270 => Offset(image.width - target.dy, target.dx),
            _ => target,
          };
        }

        PoseLandmark mark(PoseLandmarkType type, double x, double y) {
          final p = rotated(sensorAt(x, y), rotation.rawValue);
          return PoseLandmark(
            type: type,
            x: p.dx,
            y: p.dy,
            z: 0,
            likelihood: 1,
          );
        }

        final frame = CameraPoseSource.toFrame(
          Pose(
            landmarks: {
              PoseLandmarkType.nose: mark(PoseLandmarkType.nose, 0.5, 0.2),
              PoseLandmarkType.leftWrist: mark(
                PoseLandmarkType.leftWrist,
                0.8,
                0.9,
              ),
            },
          ),
          image: image,
          rotation: rotation,
          mirror: true,
        );
        expect(frame.aspectRatio, landscape ? 1.5 : closeTo(2 / 3, 1e-9));
        final nose = frame.points[BodyPoint.nose]!;
        final hand = frame.points[BodyPoint.leftWrist]!;
        expect(nose.x, closeTo(0.5, 1e-9));
        expect(nose.y, closeTo(0.2, 1e-9));
        // No espelho, a mão esquerda aparece à esquerda.
        expect(hand.x, closeTo(0.2, 1e-9));
        expect(hand.y, closeTo(0.9, 1e-9));
      });
    }

    test('ninguém no quadro', () {
      final frame = CameraPoseSource.toFrame(
        null,
        image: image,
        rotation: InputImageRotation.rotation270deg,
        mirror: true,
      );
      expect(frame.points, isEmpty);
      expect(frame.aspectRatio, closeTo(2 / 3, 1e-9));
    });

    test('nome da posição a partir do giro da tela', () {
      const portrait = Size(1080, 2340);
      DeviceOrientation at(int turns, Size view) =>
          CameraPoseSource.orientationOf(turns, view);
      expect(at(0, portrait), DeviceOrientation.portraitUp);
      expect(at(2, portrait), DeviceOrientation.portraitDown);
      expect(at(1, portrait.flipped), DeviceOrientation.landscapeLeft);
      expect(at(3, portrait.flipped), DeviceOrientation.landscapeRight);
    });
  });

  for (final (from, to) in [(3 / 2, 2 / 3), (2 / 3, 3 / 2)]) {
    test('girar o celular no meio não perde a seguinte: $from', () async {
      final source = _ManualSource();
      final cubit = WorkoutCubit(source);
      await cubit.start();
      source.pushUp(Duration.zero, aspectRatio: from);
      expect(cubit.state.reps, hasLength(1));
      source.pushUp(const Duration(seconds: 2), aspectRatio: to);
      expect(cubit.state.reps, hasLength(2));
      await cubit.close();
    });
  }

  test('depois da pausa a contagem segue de onde parou', () async {
    final source = _ManualSource();
    final cubit = WorkoutCubit(source);
    await cubit.start();
    source.pushUp(Duration.zero);
    expect(cubit.state.reps, hasLength(1));
    await cubit.pause();
    await cubit.start();
    source.pushUp(const Duration(seconds: 2));
    expect(cubit.state.reps, hasLength(2));
    await cubit.close();
  });

  test('uma falha ao fechar a câmera não impede de abrir de novo', () async {
    final source = _ManualSource()..failOnStop = true;
    final cubit = WorkoutCubit(source);
    await cubit.start();
    await cubit.pause();
    await cubit.start();
    expect(source.starts, 2);
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });
}
