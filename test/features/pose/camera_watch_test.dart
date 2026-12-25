import 'dart:async';
import 'dart:math';

// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/combat/domain/battle_rule.dart';
import 'package:pump_arena/features/dungeon/domain/daily_portal.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';
import 'package:pump_arena/features/face/data/device_face_camera.dart';
import 'package:pump_arena/features/face/presentation/pages/face_scan_page.dart';
import 'package:pump_arena/features/pose/data/camera_pose_source.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_source.dart';
import 'package:pump_arena/features/pose/presentation/cubit/workout_cubit.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Abre, mas só manda as imagens que o teste pedir.
class _QuietSource implements PoseSource {
  final controller = StreamController<PoseFrame>.broadcast(sync: true);
  PoseSourceError? error;

  /// Pedido de permissão na tela: a abertura espera por ele.
  Completer<void>? permission;
  int starts = 0, stops = 0;

  @override
  Stream<PoseFrame> get frames => controller.stream;
  @override
  Future<void> start() async {
    starts++;
    await permission?.future;
    if (error case final e?) throw PoseSourceException(e);
  }

  @override
  Future<void> stop() async => stops++;
  @override
  Future<void> dispose() => controller.close();

  void image(int ms, {double depth = 0}) => controller.add(
    pushUpFrame(
      depth: depth,
      aspectRatio: 2 / 3,
      timestamp: Duration(milliseconds: ms),
    ),
  );
}

/// Câmera do plugin que manda imagens até [images] parar.
class _Platform extends CameraPlatform with MockPlatformInterfaceMixin {
  Object? listError;
  int open = 0, opened = 0;
  final images = StreamController<CameraImageData>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async {
    if (listError case final e?) throw e;
    return const [
      CameraDescription(
        name: 'f',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 270,
      ),
    ];
  }

  @override
  Future<int> createCameraWithSettings(
    CameraDescription description,
    MediaSettings? settings,
  ) async {
    open++;
    return ++opened;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) => Stream.value(
    CameraInitializedEvent(
      id,
      720,
      480,
      ExposureMode.auto,
      false,
      FocusMode.auto,
      false,
    ),
  );
  @override
  Stream<CameraErrorEvent> onCameraError(int id) =>
      StreamController<CameraErrorEvent>.broadcast().stream;
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();
  @override
  Future<void> initializeCamera(
    int id, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}
  @override
  Future<double> getMinZoomLevel(int id) async => 1;
  @override
  bool supportsImageStreaming() => true;
  @override
  Stream<CameraImageData> onStreamedFrameAvailable(
    int id, {
    CameraImageStreamOptions? options,
  }) => images.stream;
  @override
  Widget buildPreview(int id) => const ColoredBox(color: Colors.green);
  @override
  Future<void> dispose(int id) async => open--;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppTheme.darkTheme;
    await GoogleFonts.pendingFonts();
  });

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  const limit = Duration(seconds: WorkoutCubit.maxSilence + 1);

  Future<void> wait(WidgetTester tester, Duration time) async {
    for (var t = Duration.zero; t < time; t += const Duration(seconds: 1)) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(360, 800),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme, home: page));
    await tester.pump();
    await tester.pump();
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  group('vigia da câmera', () {
    testWidgets('sem imagens reabre uma vez e depois avisa', (tester) async {
      final source = _QuietSource();
      final cubit = WorkoutCubit(source);
      await cubit.start();
      source.image(0);
      await wait(tester, limit);
      expect((source.starts, source.stops), (2, 1));
      expect(cubit.state.error, isNull);
      await wait(tester, limit);
      expect((source.starts, source.stops), (2, 2));
      expect(cubit.state.error, PoseSourceError.unavailable);
      await wait(tester, limit * 3);
      expect(source.starts, 2, reason: 'agora quem tenta é a pessoa');

      await cubit.start();
      source.image(100);
      expect(cubit.state.error, isNull);
      await cubit.close();
    });

    testWidgets('com imagens não reabre, e o total sobrevive à reabertura', (
      tester,
    ) async {
      final source = _QuietSource();
      final cubit = WorkoutCubit(source);
      await cubit.start();
      var ms = 0;
      void pushUp() {
        for (final d in [0, 0, 0, 0, 0.3, 0.7, 1, 1, 0.7, 0.3, 0, 0, 0]) {
          source.image(ms += 150, depth: d.toDouble());
        }
      }

      for (var i = 0; i < 20; i++) {
        source.image(ms += 100);
        await tester.pump(const Duration(seconds: 3));
      }
      expect(source.starts, 1);
      pushUp();
      await wait(tester, limit);
      expect(source.starts, 2);
      expect(cubit.state.reps, hasLength(1));
      pushUp();
      expect(cubit.state.reps, hasLength(2));
      await cubit.close();
    });

    testWidgets('uma falta curta não reabre', (tester) async {
      final source = _QuietSource();
      final cubit = WorkoutCubit(source);
      await cubit.start();
      await tester.pump(const Duration(seconds: WorkoutCubit.maxSilence - 1));
      source.image(0);
      await tester.pump(const Duration(seconds: WorkoutCubit.maxSilence - 1));
      expect(source.starts, 1);
      await cubit.close();
    });

    testWidgets('espera o pedido de permissão o quanto for', (tester) async {
      final source = _QuietSource()..permission = Completer();
      final cubit = WorkoutCubit(source);
      final starting = cubit.start();
      await wait(tester, const Duration(minutes: 1));
      expect((source.starts, source.stops), (1, 0));
      expect(cubit.state.error, isNull);
      source.permission!.complete();
      await starting;
      expect(cubit.state.loading, isFalse);
      await cubit.close();
    });

    testWidgets('em segundo plano e ao fechar não reabre', (tester) async {
      final source = _QuietSource();
      final cubit = WorkoutCubit(source);
      await cubit.start();
      await wait(tester, const Duration(seconds: 3));
      await cubit.pause();
      await wait(tester, limit * 3);
      expect((source.starts, cubit.state.error), (1, null));

      // Some enquanto a câmera ainda está abrindo.
      source.permission = Completer();
      unawaited(cubit.start());
      await tester.pump();
      final paused = cubit.pause();
      source.permission!.complete();
      await paused;
      await wait(tester, limit * 3);
      expect(source.starts, 2);

      await cubit.start();
      await cubit.close();
      await wait(tester, limit * 3);
      expect(source.starts, 3);
    });

    testWidgets('na dungeon, a apresentação não prende a tela', (tester) async {
      await show(
        tester,
        WorkoutPage(
          source: _QuietSource(),
          run: DungeonRun(Dungeon.cavernaDosGoblins),
          record: false,
        ),
      );
      await wait(tester, limit * 2);
      expect(find.text('A câmera não abriu').hitTestable(), findsOneWidget);
      expect(find.text('Voltar').hitTestable(), findsOneWidget);
      await end(tester);
    });

    testWidgets('câmera do aparelho que cai é fechada e aberta de novo', (
      tester,
    ) async {
      final platform = _Platform();
      CameraPlatform.instance = platform;
      for (final name in ['pump_arena/screen', 'google_mlkit_pose_detector']) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(name),
          (call) async => call.method == 'rotation' ? 0 : null,
        );
      }
      await show(
        tester,
        WorkoutPage(source: CameraPoseSource(), record: false),
      );
      await tester.pump(const Duration(seconds: 1));
      expect((platform.open, platform.opened), (1, 1));
      await wait(tester, limit + const Duration(seconds: 1));
      expect((platform.open, platform.opened), (1, 2));
      platform.listError = PlatformException(code: 'CameraUnavailable');
      await wait(tester, limit + const Duration(seconds: 2));
      expect(platform.open, 0);
      expect(find.text('A câmera não abriu'), findsOneWidget);
      await end(tester);
    });
  });

  testWidgets('leitura do rosto avisa se nem listar as câmeras der certo', (
    tester,
  ) async {
    final platform = _Platform()
      ..listError = PlatformException(code: 'CameraUnavailable');
    CameraPlatform.instance = platform;
    await show(tester, FaceScanPage(camera: DeviceFaceCamera()));
    expect(find.text('A câmera não respondeu.'), findsOneWidget);
    expect(find.text('Montar à mão'), findsOneWidget);
    platform.listError = null;
    await tester.tap(find.text('TENTAR DE NOVO'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('TIRAR FOTO'), findsOneWidget);
    await end(tester);
  });

  testWidgets('aviso de câmera cabe ou rola com o celular deitado', (
    tester,
  ) async {
    for (final error in PoseSourceError.values) {
      for (final size in const [
        Size(360, 800),
        Size(800, 360),
        Size(740, 340),
        Size(640, 320),
      ]) {
        await show(
          tester,
          WorkoutPage(source: _QuietSource()..error = error, record: false),
          size: size,
        );
        expect(tester.takeException(), isNull, reason: '$error em $size');
        await tester.ensureVisible(find.text('Voltar'));
        await tester.pump();
        expect(find.text('Voltar').hitTestable(), findsOneWidget);
        await end(tester);
      }
    }
  });

  testWidgets('aviso de golpe raso nunca mostra a porcentagem pedida', (
    tester,
  ) async {
    var day = DateTime(2026, 12, 24);
    while (DailyPortal.of(day).rule != BattleRule.depth ||
        DailyPortal.of(day).exercise != Exercise.pushUp) {
      day = DateTime(day.year, day.month, day.day + 1);
    }
    List<PoseFrame> rep(double depth) => [
      for (var ms = 0; ms <= 4500; ms += 50)
        pushUpFrame(
          depth: ms < 2000 || ms > 4000
              ? 0
              : depth * (1 - cos(pi * (ms - 2000) / 1000)) / 2,
          aspectRatio: 2 / 3,
          timestamp: Duration(milliseconds: ms),
        ),
    ];
    // A profundidade que dá quase 40%, e arredonda para 40.
    final depth = [for (var d = 0.7; d < 1; d += 0.0005) d].firstWhere((d) {
      final analyzer = ExerciseAnalyzer(Exercise.pushUp);
      final amplitude = [
        for (final frame in rep(d)) ?analyzer.analyze(frame).rep?.amplitude,
      ].firstOrNull;
      return amplitude != null && amplitude >= 0.395 && amplitude < 0.4;
    });
    final source = _QuietSource();
    await show(
      tester,
      WorkoutPage(
        source: source,
        run: DungeonRun(DailyPortal.of(day).dungeon, random: Random(1)),
        record: false,
      ),
    );
    for (final frame in rep(depth)) {
      source.controller.add(frame);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('SEM DANO  ·  39% de 40%'), findsOneWidget);
    await end(tester);
  });
}
