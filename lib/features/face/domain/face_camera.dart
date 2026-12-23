import 'package:flutter/widgets.dart';

import '../../hunter/domain/avatar.dart';

enum FaceCameraError { noCamera, permissionDenied, unavailable }

class FaceCameraException implements Exception {
  const FaceCameraException(this.error);
  final FaceCameraError error;
}

/// De onde vem a foto do rosto e a leitura dela.
abstract interface class FaceCamera {
  /// Lança [FaceCameraException] se não puder abrir.
  Future<void> start();

  /// Imagem ao vivo, que preenche o espaço dado.
  Widget preview(BuildContext context);

  /// Tira a foto, lê e a apaga. Nulo se não achar um rosto.
  Future<Avatar?> capture();

  Future<void> dispose();
}
