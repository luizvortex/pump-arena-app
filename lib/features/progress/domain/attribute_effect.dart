import '../../combat/domain/hunter_power.dart';
import '../../hunter/domain/hunter_class.dart';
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
  static const maxDefense = 0.20;
  static const maxHealth = 20.0;
  static const halfway = 150;

  static double _share(int points) => points / (points + halfway);

  static double damage(int points) => maxDamage * _share(points);
  static double crit(int points) => maxCrit * _share(points);
  static Duration combo(int points) => maxCombo * _share(points);

  static double defense(int points) => maxDefense * _share(points);

  /// Uma casa decimal, como toda vida.
  static double health(int points) =>
      (maxHealth * _share(points) * 10).round() / 10;

  static HunterPower of(Progress progress, {HunterClass? hunterClass}) =>
      HunterPower(
        specialty: hunterClass?.specialty,
        damageBonus: damage(progress.earned(Attribute.strength)),
        critBonus: crit(progress.earned(Attribute.focus)),
        comboBonus: combo(progress.earned(Attribute.agility)),
        defense: defense(progress.earned(Attribute.endurance)),
        healthBonus: health(progress.earned(Attribute.vitality)),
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
      Attribute.endurance => '${number(defense(points) * 100)}% de defesa',
      Attribute.vitality =>
        '+${health(points).toStringAsFixed(1).replaceAll('.', ',')} de vida',
    };
  }
}
