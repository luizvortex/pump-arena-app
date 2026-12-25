import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'photo_camera.dart';

/// Câmera do aparelho. Quem herda só diz como ler a foto.
abstract class DevicePhotoCamera<T> implements PhotoCamera<T> {
  DevicePhotoCamera(this._direction);

  final CameraLensDirection _direction;
  CameraController? _camera;
  bool _disposed = false;

  @protected
  Future<T?> read(File photo);

  @override
  Future<void> start() async {
    CameraController? camera;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw const CameraFailure(CameraError.noCamera);
      camera = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == _direction,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.high,
        enableAudio: false,
      );
      await camera.initialize();
      if (_disposed) return await camera.dispose();
      _camera = camera;
    } on CameraFailure {
      rethrow;
    } on Object catch (e) {
      // Listar as câmeras também falha, e não com CameraException.
      debugPrint('Câmera não abriu: $e');
      try {
        await camera?.dispose();
      } on Object catch (e) {
        debugPrint('Câmera não fechou: $e');
      }
      throw CameraFailure(
        e is CameraException && e.code.startsWith('CameraAccess')
            ? CameraError.permissionDenied
            : CameraError.unavailable,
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
  Future<T?> capture() async {
    final camera = _camera;
    if (camera == null) return null;
    File? file;
    try {
      file = File((await camera.takePicture()).path);
      return await read(file);
    } on CameraException {
      throw const CameraFailure(CameraError.unavailable);
    } on PlatformException {
      throw const CameraFailure(CameraError.unavailable);
    } finally {
      if (file != null && file.existsSync()) await file.delete();
    }
  }

  @override
  @mustCallSuper
  Future<void> dispose() async {
    _disposed = true;
    final camera = _camera;
    _camera = null;
    await camera?.dispose();
  }
}
