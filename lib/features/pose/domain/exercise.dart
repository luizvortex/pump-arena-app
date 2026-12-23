import 'pose_frame.dart';

/// Limiares, em graus, que definem uma repetição.
class RepThresholds {
  const RepThresholds({
    required this.bent,
    required this.extended,
    required this.full,
  });

  final double bent;
  final double extended;

  /// Ângulo da amplitude máxima.
  final double full;

  /// Quanto o movimento entrou na zona de poder: 0 = só o bastante para valer,
  /// 1 = amplitude máxima. É a base para as regras de dano e crítico.
  double amplitude(double angle) =>
      ((bent - angle) / (bent - full)).clamp(0.0, 1.0);
}

/// Exercícios que a câmera sabe contar. Os limiares são ponto de partida;
/// calibrar com usuários reais.
enum Exercise {
  pushUp(
    singular: 'flexão',
    plural: 'flexões',
    damage: 3,
    thresholds: RepThresholds(bent: 90, extended: 160, full: 65),
    // Ângulo do cotovelo.
    left: [
      BodyPoint.leftShoulder,
      BodyPoint.leftElbow,
      BodyPoint.leftWrist,
      BodyPoint.leftHip,
    ],
    right: [
      BodyPoint.rightShoulder,
      BodyPoint.rightElbow,
      BodyPoint.rightWrist,
      BodyPoint.rightHip,
    ],
    positionHint: 'Fique em posição de flexão',
    startHint: 'Estenda os braços',
    bendHint: 'DESÇA',
    extendHint: 'SUBA',
    deeperHint: 'Desça mais para acender o fogo',
    cameraTip: 'É assim que ela enxerga o cotovelo dobrar.',
  ),

  /// Com os joelhos dobrados, deitado o quadril mede de 120 a 135 graus. Por
  /// isso a posição inicial vale a partir de 115, e não de 130.
  sitUp(
    singular: 'abdominal',
    plural: 'abdominais',
    damage: 2,
    thresholds: RepThresholds(bent: 80, extended: 115, full: 50),
    // Ângulo do quadril.
    left: [
      BodyPoint.leftShoulder,
      BodyPoint.leftHip,
      BodyPoint.leftKnee,
      BodyPoint.leftHip,
    ],
    right: [
      BodyPoint.rightShoulder,
      BodyPoint.rightHip,
      BodyPoint.rightKnee,
      BodyPoint.rightHip,
    ],
    positionHint: 'Deite de costas, joelhos dobrados',
    startHint: 'Deite as costas no chão',
    bendHint: 'SUBA',
    extendHint: 'DESÇA',
    deeperHint: 'Suba mais para acender o fogo',
    cameraTip: 'É assim que ela enxerga o tronco subir.',
  );

  const Exercise({
    required this.singular,
    required this.plural,
    required this.damage,
    required this.thresholds,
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

  /// Os três pontos do ângulo medido (o vértice é o do meio) e o quadril.
  final List<BodyPoint> left;
  final List<BodyPoint> right;

  final String positionHint;
  final String startHint;
  final String bendHint;
  final String extendHint;
  final String deeperHint;
  final String cameraTip;

  String count(int n) => '$n ${n == 1 ? singular : plural}';
}
