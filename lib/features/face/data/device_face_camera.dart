import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../core/camera/device_photo_camera.dart';
import '../../hunter/domain/avatar.dart';
import '../domain/face_reading.dart';

/// Câmera frontal + ML Kit, tudo no aparelho.
class DeviceFaceCamera extends DevicePhotoCamera<Avatar> {
  DeviceFaceCamera() : super(CameraLensDirection.front);

  final _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  @override
  Future<Avatar?> read(File file) async {
    final faces = await _detector.processImage(InputImage.fromFile(file));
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
    final mouth = _mouthOf(
      points(FaceContourType.upperLipTop),
      points(FaceContourType.upperLipBottom),
      points(FaceContourType.lowerLipBottom),
    );
    return FaceGeometry(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      jawWidth: (jawRight.x - jawLeft.x).toDouble(),
      eyeOpening: opening,
      lipFullness: mouth?.fullness,
      cornerLift: mouth?.lift ?? 0,
    );
  }

  static ({double fullness, double lift})? _mouthOf(
    List<Point<int>> top,
    List<Point<int>> line,
    List<Point<int>> bottom,
  ) {
    if (top.length < 3 || line.length < 3 || bottom.length < 3) return null;
    final all = [...top, ...bottom];
    final left = all.reduce((a, b) => a.x <= b.x ? a : b);
    final right = all.reduce((a, b) => a.x >= b.x ? a : b);
    final width = right.x - left.x;
    if (width <= 0) return null;
    final center = (left.x + right.x) / 2;
    int middle(List<Point<int>> lip) => lip
        .reduce((a, b) => (a.x - center).abs() <= (b.x - center).abs() ? a : b)
        .y;
    return (
      fullness: (middle(bottom) - middle(top)) / width,
      lift: (middle(line) - (left.y + right.y) / 2) / width,
    );
  }

  @override
  Future<void> dispose() async {
    await super.dispose();
    await _detector.close();
  }
}
