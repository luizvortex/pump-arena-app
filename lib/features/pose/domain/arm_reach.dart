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

  double _length = 0;
  Duration _at = Duration.zero;

  void reset() => _length = 0;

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
    if (_length == 0) {
      _length = length;
    } else {
      final dt = (frame.timestamp - _at).inMicroseconds / 1e6;
      final speed = length > _length ? _grow : _shrink;
      _length += (length - _length) * (1 - exp(-dt / speed));
    }
    _at = frame.timestamp;
    if (_length <= 0) return seen;

    final reach = distance(shoulder, wrist, frame.aspectRatio) / _length;
    final angle = 2 * asin(reach.clamp(0.0, 1.0)) * 180 / pi;
    return angle < _reliable ? angle : max(seen, angle);
  }
}
