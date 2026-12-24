import 'dart:math';

import 'pose_frame.dart';
import 'pose_geometry.dart';

/// Estima o cotovelo pela distância entre ombro e mão, comparada ao tamanho
/// do braço. Ela quase não muda com a câmera torta ou o cotovelo aberto, ao
/// contrário do ângulo visto na imagem.
class ArmReach {
  /// O braço "cresce" depressa e encolhe devagar: dobrado e apontado para a
  /// câmera ele parece mais curto do que é.
  static const _grow = 0.15;
  static const _shrink = 8.0;

  /// Perto de esticado a distância muda pouco e o tremor engana; ali vale o
  /// ângulo visto.
  static const _reliable = 120.0;

  Duration? _start;
  double _length = 0;
  Duration _at = Duration.zero;

  /// Tamanhos das últimas imagens: um cotovelo fora do lugar em uma ou duas
  /// delas não pode "esticar" o braço, senão tudo depois parece dobrado.
  final List<({Duration at, double length})> _recent = [];

  /// Por tempo: em celular lento, três imagens já seriam meia repetição.
  static const _window = Duration(milliseconds: 160);

  /// Tamanho do braço, em frações da altura da imagem; 0 sem medida.
  double get length => _length;

  void reset() {
    _length = 0;
    _start = null;
    _recent.clear();
  }

  double elbow(
    double seen,
    Keypoint shoulder,
    Keypoint elbow,
    Keypoint wrist,
    PoseFrame frame,
  ) {
    final length =
        distance(shoulder, elbow, frame.aspectRatio) +
        distance(elbow, wrist, frame.aspectRatio);
    final now = frame.timestamp;
    _recent
      ..removeWhere((r) => now - r.at > _window)
      ..add((at: now, length: length));
    final grown = _recent.map((r) => r.length).reduce(min);
    // As primeiras imagens também podem vir erradas.
    if (now - (_start ??= now) <= _window) {
      _length = length;
    } else {
      final dt = (now - _at).inMicroseconds / 1e6;
      final (target, speed) = grown > _length
          ? (grown, _grow)
          : (min(length, _length), _shrink);
      _length += (target - _length) * (1 - exp(-dt / speed));
    }
    _at = now;
    if (_length <= 0) return seen;

    final reach = distance(shoulder, wrist, frame.aspectRatio) / _length;
    final angle = 2 * asin(reach.clamp(0.0, 1.0)) * 180 / pi;
    return angle < _reliable ? angle : max(seen, angle);
  }
}
