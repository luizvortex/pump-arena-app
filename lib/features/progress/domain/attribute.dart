import '../../hunter/domain/hunter_class.dart';
import '../../pose/domain/exercise.dart';

/// Vitalidade cresce com os hábitos; foco, com as tarefas e o baú do dia.
enum Attribute {
  strength('Força', Exercise.pushUp),
  agility('Agilidade', Exercise.squat),
  endurance('Resistência', Exercise.sitUp),
  vitality('Vitalidade', null),
  focus('Foco', null);

  const Attribute(this.label, this.exercise);

  final String label;

  /// O exercício que faz este atributo crescer; nulo se é a rotina.
  final Exercise? exercise;

  /// Valor inicial, conforme o perfil da classe.
  int base(HunterClass hunterClass) {
    final a = hunterClass.attributes;
    return switch (this) {
      strength => (a.strength * 10).round(),
      agility => (a.agility * 10).round(),
      endurance => (a.endurance * 10).round(),
      vitality => (a.vitality * 10).round(),
      focus => (a.focus * 10).round(),
    };
  }
}
