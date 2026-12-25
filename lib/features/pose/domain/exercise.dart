import 'pose_frame.dart';

/// Limiares, em graus, que definem uma repetição.
class RepThresholds {
  const RepThresholds({
    required this.bent,
    required this.extended,
    required this.full,
    double? power,
  }) : power = power ?? bent;

  /// Abaixo dele a repetição vale.
  final double bent;
  final double extended;

  /// Onde começa a zona de poder.
  final double power;

  /// Ângulo da amplitude máxima.
  final double full;

  /// Quanto o movimento entrou na zona de poder: 0 = só o bastante para valer,
  /// 1 = amplitude máxima. É a base para as regras de dano e crítico.
  double amplitude(double angle) =>
      ((power - angle) / (power - full)).clamp(0.0, 1.0);
}

/// Como o corpo precisa estar para a contagem valer.
enum Posture {
  lying,

  /// Deitado só na posição inicial; depois o tronco sobe.
  lyingAtStart,
  standing,
}

/// Exercícios que a câmera sabe contar. Os limiares são ponto de partida;
/// calibrar com usuários reais.
enum Exercise {
  pushUp(
    singular: 'flexão',
    plural: 'flexões',
    damage: 3,
    // Há folga: com a câmera e o cotovelo aberto, 90 graus reais medem um pouco
    // mais, e nem todos travam o braço em cima. Em vídeo real, com o peito no
    // chão o cotovelo mede de 41 a 50 graus.
    thresholds: RepThresholds(bent: 95, extended: 145, power: 90, full: 45),
    posture: Posture.lying,
    // Ângulo do cotovelo.
    left: [BodyPoint.leftShoulder, BodyPoint.leftElbow, BodyPoint.leftWrist],
    right: [
      BodyPoint.rightShoulder,
      BodyPoint.rightElbow,
      BodyPoint.rightWrist,
    ],
    positionHint: 'Fique em posição de flexão',
    startHint: 'Estenda os braços',
    bendHint: 'DESÇA',
    extendHint: 'SUBA',
    deeperHint: 'Desça mais para acender o fogo',
    cameraTip:
        'O app reconhece sozinho. Deixe os dois braços à vista de frente.',
  ),

  /// Com os joelhos dobrados, deitado o quadril mede de 120 a 135 graus. Por
  /// isso a posição inicial vale a partir de 115, e não de 130.
  sitUp(
    singular: 'abdominal',
    plural: 'abdominais',
    damage: 2,
    thresholds: RepThresholds(bent: 80, extended: 115, full: 50),
    posture: Posture.lyingAtStart,
    // Ângulo do quadril.
    left: [BodyPoint.leftShoulder, BodyPoint.leftHip, BodyPoint.leftKnee],
    right: [BodyPoint.rightShoulder, BodyPoint.rightHip, BodyPoint.rightKnee],
    positionHint: 'Deite de costas, joelhos dobrados',
    startHint: 'Deite as costas no chão',
    bendHint: 'SUBA',
    extendHint: 'DESÇA',
    deeperHint: 'Suba mais para acender o fogo',
    cameraTip: 'De lado, a câmera enxerga o tronco subir.',
  ),
  squat(
    singular: 'agachamento',
    plural: 'agachamentos',
    damage: 4,
    thresholds: RepThresholds(bent: 100, extended: 160, full: 70),
    posture: Posture.standing,
    // Ângulo do joelho.
    left: [BodyPoint.leftHip, BodyPoint.leftKnee, BodyPoint.leftAnkle],
    right: [BodyPoint.rightHip, BodyPoint.rightKnee, BodyPoint.rightAnkle],
    positionHint: 'Fique em pé, de lado',
    startHint: 'Estenda as pernas',
    bendHint: 'DESÇA',
    extendHint: 'SUBA',
    deeperHint: 'Desça mais para acender o fogo',
    cameraTip: 'De lado, a câmera enxerga o joelho dobrar.',
  );

  const Exercise({
    required this.singular,
    required this.plural,
    required this.damage,
    required this.thresholds,
    required this.posture,
    required this.left,
    required this.right,
    required this.positionHint,
    required this.startHint,
    required this.bendHint,
    required this.extendHint,
    required this.deeperHint,
    required this.cameraTip,
  });

  final String singular;
  final String plural;

  /// Dano base por repetição.
  final double damage;
  final RepThresholds thresholds;

  final Posture posture;

  /// Os três pontos do ângulo medido; o vértice é o do meio.
  final List<BodyPoint> left;
  final List<BodyPoint> right;

  final String positionHint;
  final String startHint;
  final String bendHint;
  final String extendHint;
  final String deeperHint;
  final String cameraTip;

  /// Com espaço que não quebra linha.
  String count(int n) => '$n\u00A0${n == 1 ? singular : plural}';
}
