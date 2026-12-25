import 'package:flutter/services.dart';

const _channel = MethodChannel('pump_arena/screen');

/// Telas que pedem luz agora. Quando uma troca pela outra, a nova pede antes
/// de a antiga soltar.
int _holders = 0;

/// Impede a tela de apagar. Cada tela que liga precisa desligar uma vez.
/// Só tem efeito no Android por enquanto.
Future<void> keepScreenOn(bool enabled) async {
  final before = _holders > 0;
  _holders += enabled ? 1 : -1;
  if (before == _holders > 0) return;
  try {
    await _channel.invokeMethod<void>('keepOn', enabled);
  } on MissingPluginException {
    // Plataforma sem suporte: segue o tempo limite padrão do sistema.
  }
}
