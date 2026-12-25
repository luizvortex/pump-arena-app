import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../domain/pose_frame.dart';
import '../domain/pose_source.dart';
import '../domain/session_recorder.dart';
import 'latest_only.dart';

/// Câmera frontal + ML Kit, tudo no aparelho.
class CameraPoseSource implements PoseSource {
  final _frames = StreamController<PoseFrame>.broadcast();
  final _clock = Stopwatch();

  /// Câmera pronta para exibição, ou nulo enquanto parada.
  final ValueNotifier<CameraController?> preview = ValueNotifier(null);

  PoseDetector? _detector;

  /// Uma por abertura da câmera: a análise presa de uma sessão não trava a
  /// seguinte.
  LatestOnly<_Shot>? _queue;

  /// Sem resposta do ML Kit por este tempo, segue para a próxima imagem.
  static const _timeout = Duration(seconds: 5);

  /// Uma câmera presa pelo sistema pode nunca responder ao abrir ou fechar.
  static const _openTimeout = Duration(seconds: 10);
  static const _closeTimeout = Duration(seconds: 3);

  /// A câmera já abriu uma vez: não há mais pedido de permissão a esperar.
  bool _allowed = false;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  static const _screen = MethodChannel('pump_arena/screen');

  /// Giro atual da tela, em quartos de volta; nulo se o Android não informou.
  int? _turns;
  Timer? _turnsTimer;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start() async {
    if (preview.value != null) return;

    CameraController? camera;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const PoseSourceException(PoseSourceError.noCamera);
      }
      camera = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: _isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      final opening = camera.initialize();
      await (_allowed ? opening.timeout(_openTimeout) : opening);
      _allowed = true;
      await _describe(camera, cameras);
      final opened = camera;
      final detector = _detector = PoseDetector(options: PoseDetectorOptions());
      final queue = _queue = LatestOnly(
        (shot) => _analyze(opened, detector, shot),
      );
      if (_isAndroid) {
        await _readTurns(opened);
        _turnsTimer = Timer.periodic(
          const Duration(milliseconds: 500),
          (_) => _readTurns(opened),
        );
      }
      _clock.start();
      await camera.startImageStream((image) {
        if (preview.value != opened) return;
        final kept = queue.add((
          image: image,
          at: _clock.elapsed,
          rotation: _rotationOf(opened),
        ));
        SessionRecorder.last?.onImage(replaced: !kept);
      });
      preview.value = camera;
    } on PoseSourceException {
      rethrow;
    } on Object catch (e) {
      debugPrint('Câmera não abriu: $e');
      await _release(camera);
      throw PoseSourceException(
        e is CameraException && e.code.startsWith('CameraAccess')
            ? PoseSourceError.permissionDenied
            : PoseSourceError.unavailable,
      );
    }
  }

  /// Anota no diagnóstico qual câmera foi aberta.
  Future<void> _describe(
    CameraController camera,
    List<CameraDescription> cameras,
  ) async {
    final recorder = SessionRecorder.last;
    if (recorder == null) return;
    double? minZoom;
    try {
      minZoom = await camera.getMinZoomLevel();
    } on Object catch (e) {
      debugPrint('Zoom não lido: $e');
    }
    recorder.camera
      ..['name'] = camera.description.name
      ..['lens'] = camera.description.lensDirection.name
      ..['sensor'] = camera.description.sensorOrientation
      ..['minZoom'] = minZoom
      ..['frontCameras'] = cameras
          .where((c) => c.lensDirection == CameraLensDirection.front)
          .length;
  }

  Future<void> _analyze(
    CameraController camera,
    PoseDetector detector,
    _Shot shot,
  ) async {
    if (preview.value != camera) return;
    final (:image, at: timestamp, :rotation) = shot;
    final List<Pose> poses;
    try {
      poses = await detector
          .processImage(
            InputImage.fromBytes(
              bytes: image.planes.first.bytes,
              metadata: InputImageMetadata(
                size: Size(image.width.toDouble(), image.height.toDouble()),
                rotation: rotation,
                format: _isAndroid
                    ? InputImageFormat.nv21
                    : InputImageFormat.bgra8888,
                bytesPerRow: image.planes.first.bytesPerRow,
              ),
            ),
          )
          .timeout(_timeout);
    } on Object {
      SessionRecorder.last?.onFailure();
      rethrow;
    }
    // A câmera pode ter fechado durante a análise.
    if (_frames.isClosed || preview.value != camera) return;
    SessionRecorder.last?.onAnalyzed(
      delay: _clock.elapsed - timestamp,
      size: '${image.width}x${image.height}',
      rotation: rotation.rawValue,
    );

    _frames.add(
      toFrame(
        poses.firstOrNull,
        timestamp: timestamp,
        image: Size(image.width.toDouble(), image.height.toDouble()),
        // No Android a imagem chega deitada, sem espelhar, e o ML Kit devolve
        // os pontos já girados; no iOS ela já chega em pé e espelhada.
        rotation: _isAndroid ? rotation : InputImageRotation.rotation0deg,
        mirror:
            _isAndroid &&
            camera.description.lensDirection == CameraLensDirection.front,
      ),
    );
  }

  /// Pontos em pé, de 0 a 1, como no espelho quando [mirror].
  @visibleForTesting
  static PoseFrame toFrame(
    Pose? pose, {
    required Size image,
    required InputImageRotation rotation,
    required bool mirror,
    Duration timestamp = Duration.zero,
  }) {
    final upright =
        rotation == InputImageRotation.rotation90deg ||
            rotation == InputImageRotation.rotation270deg
        ? image.flipped
        : image;
    return PoseFrame(
      aspectRatio: upright.aspectRatio,
      timestamp: timestamp,
      points: pose == null
          ? const {}
          : _toPoints(pose, upright.width, upright.height, mirror),
    );
  }

  static Map<BodyPoint, Keypoint> _toPoints(
    Pose pose,
    double width,
    double height,
    bool mirror,
  ) {
    final points = <BodyPoint, Keypoint>{};
    for (final point in BodyPoint.values) {
      final mark = pose.landmarks[PoseLandmarkType.values.byName(point.name)];
      if (mark == null) continue;
      final x = mark.x / width;
      points[point] = Keypoint(
        mirror ? 1 - x : x,
        mark.y / height,
        mark.likelihood,
      );
    }
    return points;
  }

  InputImageRotation _rotationOf(CameraController camera) {
    final sensor = camera.description.sensorOrientation;
    if (!_isAndroid) {
      return InputImageRotationValue.fromRawValue(sensor) ??
          InputImageRotation.rotation0deg;
    }
    return imageRotation(
      sensor: sensor,
      turns:
          _turns ??
          _turnsOf(settledOrientation(camera.value.deviceOrientation, _view)),
      front: camera.description.lensDirection == CameraLensDirection.front,
    );
  }

  static Size get _view =>
      PlatformDispatcher.instance.implicitView?.physicalSize ?? Size.zero;

  /// Quanto girar a imagem do sensor para ela ficar em pé, com a tela girada
  /// [turns] quartos de volta.
  @visibleForTesting
  static InputImageRotation imageRotation({
    required int sensor,
    required int turns,
    required bool front,
  }) {
    final screen = turns * 90;
    final degrees = (front ? sensor + screen : sensor - screen + 360) % 360;
    return InputImageRotationValue.fromRawValue(degrees) ??
        InputImageRotation.rotation0deg;
  }

  static int _turnsOf(DeviceOrientation orientation) => switch (orientation) {
    DeviceOrientation.portraitUp => 0,
    DeviceOrientation.landscapeLeft => 1,
    DeviceOrientation.portraitDown => 2,
    DeviceOrientation.landscapeRight => 3,
  };

  /// O mesmo nome que o plugin dá para o giro da tela.
  @visibleForTesting
  static DeviceOrientation orientationOf(int turns, Size view) =>
      view.width > view.height
      ? (turns < 2
            ? DeviceOrientation.landscapeLeft
            : DeviceOrientation.landscapeRight)
      : (turns < 2
            ? DeviceOrientation.portraitUp
            : DeviceOrientation.portraitDown);

  /// Pergunta ao Android como a tela está. O plugin só avisa quando o sensor
  /// se mexe, e o celular já parado no chão pode ficar com a posição antiga.
  Future<void> _readTurns(CameraController camera) async {
    try {
      _turns = await _screen.invokeMethod<int>('rotation');
    } on Object {
      _turns = null; // vale o que o plugin disser
    }
    final turns = _turns;
    if (turns == null || preview.value != camera) return;
    // Acerta também o preview.
    final orientation = orientationOf(turns, _view);
    if (camera.value.deviceOrientation != orientation) {
      camera.value = camera.value.copyWith(deviceOrientation: orientation);
    }
  }

  /// Sem resposta do Android: se o plugin discorda da tela, vale a tela.
  @visibleForTesting
  static DeviceOrientation settledOrientation(
    DeviceOrientation reported,
    Size view,
  ) {
    final landscape =
        reported == DeviceOrientation.landscapeLeft ||
        reported == DeviceOrientation.landscapeRight;
    if (view.width == view.height || landscape == view.width > view.height) {
      return reported;
    }
    return landscape
        ? DeviceOrientation.portraitUp
        : DeviceOrientation.landscapeLeft;
  }

  @override
  Future<void> stop() async {
    final camera = preview.value;
    preview.value = null; // tira o preview da tela antes de liberar a câmera
    await _release(camera);
  }

  /// Uma falha ao fechar não impede de fechar o resto.
  Future<void> _release(CameraController? camera) async {
    _clock.stop();
    _turnsTimer?.cancel();
    _turnsTimer = null;
    final queue = _queue;
    final detector = _detector;
    _queue = null;
    _detector = null;
    try {
      await camera?.dispose().timeout(_closeTimeout);
    } on Object catch (e) {
      debugPrint('Câmera não fechou: $e');
    }
    try {
      // Fechar o detector no meio de uma análise pode deixá-la sem resposta.
      await queue?.close().timeout(
        const Duration(seconds: 1),
        onTimeout: () {},
      );
      await detector?.close();
    } on Object catch (e) {
      debugPrint('Detector não fechou: $e');
    }
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _frames.close();
    preview.dispose();
  }
}

typedef _Shot = ({CameraImage image, Duration at, InputImageRotation rotation});
