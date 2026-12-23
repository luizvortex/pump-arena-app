import 'package:flutter/services.dart';

const _channel = MethodChannel('pump_arena/screen');

/// Impede a tela de apagar. Só tem efeito no Android por enquanto.
Future<void> keepScreenOn(bool enabled) async {
  try {
    await _channel.invokeMethod<void>('keepOn', enabled);
  } on MissingPluginException {
    // Plataforma sem suporte: segue o tempo limite padrão do sistema.
  }
}
