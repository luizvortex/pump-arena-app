import 'dart:math';

import 'pose_frame.dart';

/// Ângulo em graus (0 a 180) no vértice [b], formado por [a]-[b]-[c].
///
/// As coordenadas são normalizadas, então x é multiplicado pelo
/// [aspectRatio] para o ângulo não sair distorcido.
double angleAt(Keypoint a, Keypoint b, Keypoint c, double aspectRatio) {
  final radians =
      atan2(c.y - b.y, (c.x - b.x) * aspectRatio) -
      atan2(a.y - b.y, (a.x - b.x) * aspectRatio);
  final degrees = (radians * 180 / pi).abs();
  return degrees > 180 ? 360 - degrees : degrees;
}

/// Inclinação da linha [a]-[b]: 0 = deitada, 90 = em pé.
double inclination(Keypoint a, Keypoint b, double aspectRatio) =>
    atan2((a.y - b.y).abs(), ((a.x - b.x) * aspectRatio).abs()) * 180 / pi;

/// Distância em frações da altura da imagem.
double distance(Keypoint a, Keypoint b, double aspectRatio) =>
    Point(a.x * aspectRatio, a.y).distanceTo(Point(b.x * aspectRatio, b.y));
