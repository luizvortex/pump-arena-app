import 'package:flutter/foundation.dart';

/// Faz um trabalho por vez e guarda só o item mais novo dos que chegam no
/// meio: ao terminar, ele começa na hora em vez de esperar o próximo.
class LatestOnly<T> {
  LatestOnly(this._work);

  final Future<void> Function(T item) _work;

  ({T item})? _next;
  bool _closed = false;
  Future<void>? _running;

  /// Devolve falso se o item tomou o lugar de outro que não será analisado.
  bool add(T item) {
    if (_closed) return true;
    if (_running != null) {
      final free = _next == null;
      _next = (item: item);
      return free;
    }
    _running = _drain(item);
    return true;
  }

  Future<void> _drain(T first) async {
    ({T item})? current = (item: first);
    while (current != null) {
      try {
        await _work(current.item);
      } on Object catch (error) {
        // Uma imagem com problema não pode parar as seguintes.
        debugPrint('Falha ao analisar imagem: $error');
      }
      current = _next;
      _next = null;
    }
    _running = null;
  }

  /// Não começa mais nada e espera o que está em andamento.
  Future<void> close() async {
    _closed = true;
    _next = null;
    await _running;
  }
}
