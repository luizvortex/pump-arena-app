import 'pose_frame.dart';
import 'pose_geometry.dart';

/// Diz se as mãos estão firmes no chão. Na flexão só o corpo se move; quem
/// ainda está se ajeitando mexe as mãos.
class PlantedHands {
  /// Quanto a mão pode oscilar, em relação ao tamanho do braço.
  static const _tolerance = 0.3;

  /// Fora do lugar por menos que isso é falha da detecção.
  static const _glitch = Duration(milliseconds: 250);

  /// Há quanto tempo as mãos precisam estar paradas quando a repetição fecha.
  static const settle = Duration(milliseconds: 700);

  final Map<BodyPoint, Keypoint> _anchors = {};
  Duration _since = Duration.zero;
  Duration? _awaySince;

  void reset() {
    _anchors.clear();
    _awaySince = null;
  }

  /// Verdadeiro se a mão acabou de mudar de lugar.
  bool moved(BodyPoint wrist, double armLength, PoseFrame frame) {
    final now = frame.timestamp;
    final hand = frame.points[wrist]!;
    if (_anchors.isEmpty) _since = now;
    final anchor = _anchors.putIfAbsent(wrist, () => hand);
    if (distance(anchor, hand, frame.aspectRatio) <= armLength * _tolerance) {
      _awaySince = null;
      return false;
    }
    if (now - (_awaySince ??= now) < _glitch) return false;
    _anchors
      ..clear()
      ..[wrist] = hand;
    _since = now;
    _awaySince = null;
    return true;
  }

  bool settledAt(Duration now) => now - _since >= settle;
}
