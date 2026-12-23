import 'pose_frame.dart';

/// De onde vêm as poses: câmera real ou demonstração.
abstract interface class PoseSource {
  Stream<PoseFrame> get frames;

  /// Lança [PoseSourceException] se não for possível iniciar.
  Future<void> start();

  /// Pode ser iniciada de novo depois.
  Future<void> stop();

  Future<void> dispose();
}

enum PoseSourceError { permissionDenied, noCamera, unavailable }

class PoseSourceException implements Exception {
  const PoseSourceException(this.error);

  final PoseSourceError error;

  @override
  String toString() => 'PoseSourceException($error)';
}
