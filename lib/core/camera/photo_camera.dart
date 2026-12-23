import 'package:flutter/widgets.dart';

enum CameraError { noCamera, permissionDenied, unavailable }

class CameraFailure implements Exception {
  const CameraFailure(this.error);
  final CameraError error;
}

/// Tira uma foto e devolve o que leu nela, sem guardar a imagem.
abstract interface class PhotoCamera<T> {
  /// Lança [CameraFailure] se não puder abrir.
  Future<void> start();

  /// Imagem ao vivo, que preenche o espaço dado.
  Widget preview(BuildContext context);

  /// Tira a foto, lê e a apaga. Nulo se não achar o que procura.
  Future<T?> capture();

  Future<void> dispose();
}
