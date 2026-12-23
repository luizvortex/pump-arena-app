import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../domain/pose_frame.dart';
import '../domain/pose_source.dart';

/// Câmera frontal + ML Kit, tudo no aparelho.
class CameraPoseSource implements PoseSource {
  final _frames = StreamController<PoseFrame>.broadcast();
  final _clock = Stopwatch();

  /// Câmera pronta para exibição, ou nulo enquanto parada.
  final ValueNotifier<CameraController?> preview = ValueNotifier(null);

  PoseDetector? _detector;
  bool _busy = false;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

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
      await camera.initialize();
      _detector = PoseDetector(options: PoseDetectorOptions());
      _clock.start();
      await camera.startImageStream(_onImage);
      preview.value = camera;
    } on CameraException catch (e) {
      await camera?.dispose();
      await _closeDetector();
      throw PoseSourceException(
        e.code.startsWith('CameraAccess')
            ? PoseSourceError.permissionDenied
            : PoseSourceError.unavailable,
      );
    }
  }

  Future<void> _onImage(CameraImage image) async {
    // Enquanto uma imagem é analisada, as novas são descartadas.
    final camera = preview.value;
    final detector = _detector;
    if (_busy || camera == null || detector == null) return;
    _busy = true;

    try {
      final rotation = _rotationOf(camera);
      final input = InputImage.fromBytes(
        bytes: image.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: _isAndroid
              ? InputImageFormat.nv21
              : InputImageFormat.bgra8888,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
      final timestamp = _clock.elapsed;
      final poses = await detector.processImage(input);
      if (_frames.isClosed) return;

      // No Android a imagem chega deitada e o ML Kit devolve os pontos já
      // girados; no iOS ela já chega em pé e espelhada.
      final swap =
          _isAndroid &&
          (rotation == InputImageRotation.rotation90deg ||
              rotation == InputImageRotation.rotation270deg);
      final width = (swap ? image.height : image.width).toDouble();
      final height = (swap ? image.width : image.height).toDouble();
      final mirror =
          _isAndroid &&
          camera.description.lensDirection == CameraLensDirection.front;

      _frames.add(
        PoseFrame(
          aspectRatio: width / height,
          timestamp: timestamp,
          points: poses.isEmpty
              ? const {}
              : _toPoints(poses.first, width, height, mirror),
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Falha ao analisar imagem: $e');
    } finally {
      _busy = false;
    }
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
    final device = switch (camera.value.deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };
    final front = camera.description.lensDirection == CameraLensDirection.front;
    final degrees = (front ? sensor + device : sensor - device + 360) % 360;
    return InputImageRotationValue.fromRawValue(degrees) ??
        InputImageRotation.rotation0deg;
  }

  @override
  Future<void> stop() async {
    final camera = preview.value;
    preview.value = null; // tira o preview da tela antes de liberar a câmera
    _clock.stop();
    await camera?.dispose();
    await _closeDetector();
  }

  Future<void> _closeDetector() async {
    final detector = _detector;
    _detector = null;
    await detector?.close();
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _frames.close();
    preview.dispose();
  }
}
