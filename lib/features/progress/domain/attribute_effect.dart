import '../../combat/domain/hunter_power.dart';
import 'attribute.dart';
import 'progress.dart';

/// O que os atributos fazem na luta. Só conta o que a pessoa conquistou: o
/// valor inicial da classe não ajuda, para nenhuma sair na frente.
///
/// Cada ponto vale um pouco menos que o anterior, e o máximo nunca é
/// alcançado: com [halfway] pontos conquistados chega-se à metade.
abstract final class AttributeEffect {
  static const maxDamage = 0.20;
  static const maxCrit = 0.05;
  static const maxCombo = Duration(seconds: 2);
  static const halfway = 150;

  static double _share(int points) => points / (points + halfway);

  static double damage(int points) => maxDamage * _share(points);
  static double crit(int points) => maxCrit * _share(points);
  static Duration combo(int points) => maxCombo * _share(points);

  static HunterPower of(Progress progress) => HunterPower(
    damageBonus: damage(progress.earned(Attribute.strength)),
    critBonus: crit(progress.earned(Attribute.focus)),
    comboBonus: combo(progress.earned(Attribute.agility)),
  );

  /// O efeito por extenso, com [points] conquistados.
  static String describe(Attribute attribute, int points) {
    String number(double value) =>
        '+${value.toStringAsFixed(2).replaceAll('.', ',')}';
    return switch (attribute) {
      Attribute.strength => '${number(damage(points) * 100)}% de dano',
      Attribute.agility =>
        '${number(combo(points).inMicroseconds / 1e6)} s de combo',
      Attribute.focus => '${number(crit(points) * 100)}% de crítico',
      Attribute.endurance ||
      Attribute.vitality => 'Vale quando os inimigos atacarem',
    };
  }
}
