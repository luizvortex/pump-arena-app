/// Pontos do corpo usados pelo app (subconjunto dos 33 do ML Kit).
enum BodyPoint {
  nose,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
}

/// Posição de um ponto, de 0 a 1 em relação à imagem já na vertical correta.
class Keypoint {
  const Keypoint(this.x, this.y, this.likelihood);

  final double x;
  final double y;
  final double likelihood;
}

/// Resultado da análise de uma imagem. [points] vazio = ninguém no quadro.
class PoseFrame {
  const PoseFrame({
    required this.points,
    required this.aspectRatio,
    required this.timestamp,
  });

  final Map<BodyPoint, Keypoint> points;

  /// Largura / altura da imagem analisada.
  final double aspectRatio;

  /// Tempo desde o início da captura.
  final Duration timestamp;
}
