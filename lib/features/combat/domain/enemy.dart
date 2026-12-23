import '../../pose/domain/exercise.dart';

class Enemy {
  const Enemy({
    required this.name,
    required this.sprite,
    required this.hp,
    required this.attack,
    this.idleRegen = 0,
    this.exercises = const [Exercise.pushUp],
  });

  static const goblinDardo = Enemy(
    name: 'Goblin do Dardo',
    sprite: 'goblin-dardo.webp',
    hp: 10,
    attack: 3,
  );
  static const goblinBatedor = Enemy(
    name: 'Goblin Batedor',
    sprite: 'goblin-batedor.webp',
    hp: 12,
    attack: 3,
  );
  static const goblinArqueiro = Enemy(
    name: 'Goblin Arqueiro',
    sprite: 'goblin-arqueiro.webp',
    hp: 14,
    attack: 4,
  );
  static const goblinAlquimista = Enemy(
    name: 'Goblin Alquimista',
    sprite: 'goblin-alquimista.webp',
    hp: 16,
    attack: 4,
  );
  static const goblinGuerreiro = Enemy(
    name: 'Goblin Guerreiro',
    sprite: 'goblin-guerreiro.webp',
    hp: 18,
    attack: 5,
  );
  static const goblinBerserker = Enemy(
    name: 'Goblin Berserker',
    sprite: 'goblin-berserker.webp',
    hp: 22,
    attack: 6,
  );
  static const goblinTank = Enemy(
    name: 'Goblin Brutamontes',
    sprite: 'goblin-tank.webp',
    hp: 30,
    attack: 6,
  );
  static const chefeGoblin = Enemy(
    name: 'Chefe Goblin',
    sprite: 'goblin-chefe.webp',
    hp: 60,
    attack: 7,
    idleRegen: 1,
  );

  static const esqueletoArqueiro = Enemy(
    name: 'Esqueleto Arqueiro',
    sprite: 'esqueleto-arqueiro.webp',
    hp: 14,
    attack: 4,
    exercises: [Exercise.sitUp],
  );
  static const esqueletoSoldado = Enemy(
    name: 'Esqueleto Soldado',
    sprite: 'esqueleto-soldado.webp',
    hp: 18,
    attack: 5,
    exercises: [Exercise.sitUp],
  );
  static const esqueletoMago = Enemy(
    name: 'Esqueleto Mago',
    sprite: 'esqueleto-mago.webp',
    hp: 22,
    attack: 6,
    exercises: [Exercise.sitUp],
  );
  static const necromante = Enemy(
    name: 'Necromante',
    sprite: 'esqueleto-boss.webp',
    hp: 80,
    attack: 7,
    idleRegen: 1,
    exercises: [Exercise.sitUp, Exercise.pushUp],
  );

  static const slime = Enemy(
    name: 'Slime',
    sprite: 'slime-comum.webp',
    hp: 40,
    attack: 4,
    exercises: [Exercise.squat],
  );
  static const slimeDuplo = Enemy(
    name: 'Slime Duplo',
    sprite: 'slime-duplo.webp',
    hp: 52,
    attack: 5,
    exercises: [Exercise.squat],
  );
  static const slimeEspinhos = Enemy(
    name: 'Slime de Espinhos',
    sprite: 'slime-espinhos.webp',
    hp: 66,
    attack: 6,
    exercises: [Exercise.squat],
  );
  static const slimeRei = Enemy(
    name: 'Slime Rei',
    sprite: 'slime-rei.webp',
    hp: 180,
    attack: 5,
    idleRegen: 1,
    exercises: [Exercise.squat, Exercise.sitUp, Exercise.pushUp],
  );

  final String name;

  /// Arquivo em assets/game/enemies.
  final String sprite;
  final double hp;

  /// Vida que tira do Caçador a cada golpe.
  final double attack;

  /// Vida por segundo que recupera enquanto o usuário fica parado. É a
  /// condição especial dos chefes; zero nos inimigos comuns.
  final double idleRegen;

  /// O que causa dano nele. Com mais de um, a vida é dividida em partes
  /// iguais e cada parte pede o seu exercício.
  final List<Exercise> exercises;

  bool get isBoss => idleRegen > 0;

  Enemy withHp(double hp) => Enemy(
    name: name,
    sprite: sprite,
    hp: hp,
    attack: attack,
    idleRegen: idleRegen,
    exercises: exercises,
  );
}
