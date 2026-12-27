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

  static const loboDeGelo = Enemy(
    name: 'Lobo de Gelo',
    sprite: 'lobo-gelo.webp',
    hp: 31,
    attack: 4,
  );
  static const loboDeCristal = Enemy(
    name: 'Lobo de Cristal',
    sprite: 'lobo-cristal.webp',
    hp: 40,
    attack: 5,
  );
  static const cacadorDaMatilha = Enemy(
    name: 'Caçador da Matilha',
    sprite: 'lobo-cacador.webp',
    hp: 51,
    attack: 6,
  );
  static const loboAlfa = Enemy(
    name: 'Lobo Alfa',
    sprite: 'lobo-alfa.webp',
    hp: 178,
    attack: 5,
    idleRegen: 1,
    exercises: [Exercise.pushUp, Exercise.squat],
  );

  static const aranhaDaCaverna = Enemy(
    name: 'Aranha da Caverna',
    sprite: 'aranha-caverna.webp',
    hp: 22,
    attack: 4,
    exercises: [Exercise.sitUp],
  );
  static const aranhaDeVeneno = Enemy(
    name: 'Aranha de Veneno',
    sprite: 'aranha-veneno.webp',
    hp: 28,
    attack: 5,
    exercises: [Exercise.sitUp],
  );
  static const aranhaCouracada = Enemy(
    name: 'Aranha Couraçada',
    sprite: 'aranha-couraca.webp',
    hp: 36,
    attack: 5,
    exercises: [Exercise.sitUp],
  );
  static const rainhaAranha = Enemy(
    name: 'Rainha Aranha',
    sprite: 'aranha-rainha.webp',
    hp: 165,
    attack: 5,
    idleRegen: 1,
    exercises: [Exercise.sitUp, Exercise.squat],
  );

  static const orcAprendiz = Enemy(
    name: 'Orc Aprendiz',
    sprite: 'orc-aprendiz.webp',
    hp: 46,
    attack: 4,
    exercises: [Exercise.squat],
  );
  static const orcGuerreiro = Enemy(
    name: 'Orc Guerreiro',
    sprite: 'orc-guerreiro.webp',
    hp: 60,
    attack: 5,
    exercises: [Exercise.squat],
  );
  static const orcFundidor = Enemy(
    name: 'Orc Fundidor',
    sprite: 'orc-fundidor.webp',
    hp: 75,
    attack: 6,
    exercises: [Exercise.squat],
  );
  static const senhorDaForja = Enemy(
    name: 'Senhor da Forja',
    sprite: 'orc-senhor.webp',
    hp: 210,
    attack: 5,
    idleRegen: 1,
    exercises: [Exercise.squat, Exercise.pushUp],
  );

  static const sapoDoPantano = Enemy(
    name: 'Sapo do Pântano',
    sprite: 'sapo-pantano.webp',
    hp: 33,
    attack: 4,
  );
  static const bruxaDoPantano = Enemy(
    name: 'Bruxa do Pântano',
    sprite: 'bruxa-pantano.webp',
    hp: 43,
    attack: 4,
  );
  static const raizViva = Enemy(
    name: 'Raiz Viva',
    sprite: 'raiz-viva.webp',
    hp: 54,
    attack: 5,
  );
  static const bruxaAncia = Enemy(
    name: 'Bruxa Anciã',
    sprite: 'bruxa-ancia.webp',
    hp: 190,
    attack: 4,
    idleRegen: 1,
    exercises: [Exercise.pushUp, Exercise.sitUp],
  );

  static const golemDePedra = Enemy(
    name: 'Golem de Pedra',
    sprite: 'golem-pedra.webp',
    hp: 25,
    attack: 4,
    exercises: [Exercise.sitUp],
  );
  static const golemDeMusgo = Enemy(
    name: 'Golem de Musgo',
    sprite: 'golem-musgo.webp',
    hp: 32,
    attack: 5,
    exercises: [Exercise.sitUp],
  );
  static const golemDeCristal = Enemy(
    name: 'Golem de Cristal',
    sprite: 'golem-cristal.webp',
    hp: 41,
    attack: 5,
    exercises: [Exercise.sitUp],
  );
  static const golemColosso = Enemy(
    name: 'Golem Colosso',
    sprite: 'golem-colosso.webp',
    hp: 185,
    attack: 5,
    idleRegen: 1,
    exercises: [Exercise.sitUp, Exercise.squat, Exercise.pushUp],
  );

  static const cavaleiroCaido = Enemy(
    name: 'Cavaleiro Caído',
    sprite: 'cavaleiro-caido.webp',
    hp: 50,
    attack: 4,
    exercises: [Exercise.squat],
  );
  static const lanceiroCaido = Enemy(
    name: 'Lanceiro Caído',
    sprite: 'lanceiro-caido.webp',
    hp: 64,
    attack: 4,
    exercises: [Exercise.squat],
  );
  static const cavaleiroPesado = Enemy(
    name: 'Cavaleiro Pesado',
    sprite: 'cavaleiro-pesado.webp',
    hp: 82,
    attack: 5,
    exercises: [Exercise.squat],
  );
  static const reiCaido = Enemy(
    name: 'Rei Caído',
    sprite: 'rei-caido.webp',
    hp: 230,
    attack: 4,
    idleRegen: 1,
    exercises: [Exercise.squat, Exercise.sitUp, Exercise.pushUp],
  );

  static const draco = Enemy(
    name: 'Draco',
    sprite: 'draco.webp',
    hp: 38,
    attack: 4,
  );
  static const cultistaDoDragao = Enemy(
    name: 'Cultista do Dragão',
    sprite: 'cultista-dragao.webp',
    hp: 49,
    attack: 4,
  );
  static const guardiaoDourado = Enemy(
    name: 'Guardião Dourado',
    sprite: 'guardiao-dourado.webp',
    hp: 63,
    attack: 5,
  );
  static const dragaoAnciao = Enemy(
    name: 'Dragão Ancião',
    sprite: 'dragao-anciao.webp',
    hp: 220,
    attack: 4,
    idleRegen: 1,
    exercises: [Exercise.pushUp, Exercise.squat, Exercise.sitUp],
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
