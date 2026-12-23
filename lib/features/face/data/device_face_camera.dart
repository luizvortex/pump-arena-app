import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../hunter/domain/avatar.dart';
import '../domain/face_camera.dart';
import '../domain/face_reading.dart';

/// Câmera frontal + ML Kit, tudo no aparelho.
class DeviceFaceCamera implements FaceCamera {
  CameraController? _camera;
  FaceDetector? _detector;
  bool _disposed = false;

  @override
  Future<void> start() async {
    CameraController? camera;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const FaceCameraException(FaceCameraError.noCamera);
      }
      camera = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.high,
        enableAudio: false,
      );
      await camera.initialize();
      if (_disposed) return await camera.dispose();
      _camera = camera;
      _detector = FaceDetector(
        options: FaceDetectorOptions(
          enableContours: true,
          performanceMode: FaceDetectorMode.accurate,
        ),
      );
    } on CameraException catch (e) {
      await camera?.dispose();
      throw FaceCameraException(
        e.code.startsWith('CameraAccess')
            ? FaceCameraError.permissionDenied
            : FaceCameraError.unavailable,
      );
    }
  }

  @override
  Widget preview(BuildContext context) {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      return const SizedBox.expand();
    }
    // O tamanho vem deitado; a tela está em pé.
    final size = camera.value.previewSize!;
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: size.shortestSide,
        height: size.longestSide,
        child: CameraPreview(camera),
      ),
    );
  }

  @override
  Future<Avatar?> capture() async {
    final camera = _camera;
    final detector = _detector;
    if (camera == null || detector == null) return null;
    File? file;
    try {
      file = File((await camera.takePicture()).path);
      final faces = await detector.processImage(InputImage.fromFile(file));
      if (faces.isEmpty) return null;
      // A pessoa mais perto da câmera.
      final face = faces.reduce(
        (a, b) => a.boundingBox.width >= b.boundingBox.width ? a : b,
      );
      final photo = await _open(file);
      final geometry = _geometryOf(face);
      return photo == null || geometry == null
          ? null
          : avatarFromFace(photo, geometry);
    } on CameraException {
      throw const FaceCameraException(FaceCameraError.unavailable);
    } on PlatformException {
      throw const FaceCameraException(FaceCameraError.unavailable);
    } finally {
      if (file != null && file.existsSync()) await file.delete();
    }
  }

  /// O decodificador já entrega a foto em pé, como o ML Kit a enxerga.
  static Future<FacePhoto?> _open(File file) async {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    final photo = data == null
        ? null
        : FacePhoto(data.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    codec.dispose();
    return photo;
  }

  static FaceGeometry? _geometryOf(Face face) {
    List<Point<int>> points(FaceContourType type) =>
        face.contours[type]?.points ?? const [];
    final oval = points(FaceContourType.face);
    final eyes = [
      points(FaceContourType.leftEye),
      points(FaceContourType.rightEye),
    ];
    if (oval.length < 8 || eyes.any((eye) => eye.length < 4)) return null;

    (double, double) range(Iterable<int> values) =>
        (values.reduce(min).toDouble(), values.reduce(max).toDouble());
    final (left, right) = range(oval.map((p) => p.x));
    final (top, bottom) = range(oval.map((p) => p.y));

    // Pontos do contorno mais próximos da altura da boca, um de cada lado.
    final mouthY = top + 0.78 * (bottom - top);
    final center = (left + right) / 2;
    Point<int>? nearest(bool Function(Point<int>) side) {
      final candidates = oval.where(side);
      return candidates.isEmpty
          ? null
          : candidates.reduce(
              (a, b) => (a.y - mouthY).abs() <= (b.y - mouthY).abs() ? a : b,
            );
    }

    final jawLeft = nearest((p) => p.x < center);
    final jawRight = nearest((p) => p.x >= center);
    if (jawLeft == null || jawRight == null || right <= left) return null;

    var opening = 0.0;
    for (final eye in eyes) {
      final (x0, x1) = range(eye.map((p) => p.x));
      final (y0, y1) = range(eye.map((p) => p.y));
      opening += (y1 - y0) / max(1, x1 - x0) / eyes.length;
    }
    return FaceGeometry(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      jawWidth: (jawRight.x - jawLeft.x).toDouble(),
      eyeOpening: opening,
    );
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final camera = _camera;
    final detector = _detector;
    _camera = null;
    _detector = null;
    await camera?.dispose();
    await detector?.close();
  }
}
