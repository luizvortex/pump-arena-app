class Enemy {
  const Enemy({
    required this.name,
    required this.sprite,
    required this.hp,
    this.idleRegen = 0,
  });

  static const goblinDardo = Enemy(
    name: 'Goblin do Dardo',
    sprite: 'goblin-dardo.webp',
    hp: 10,
  );
  static const goblinBatedor = Enemy(
    name: 'Goblin Batedor',
    sprite: 'goblin-batedor.webp',
    hp: 12,
  );
  static const goblinArqueiro = Enemy(
    name: 'Goblin Arqueiro',
    sprite: 'goblin-arqueiro.webp',
    hp: 14,
  );
  static const goblinAlquimista = Enemy(
    name: 'Goblin Alquimista',
    sprite: 'goblin-alquimista.webp',
    hp: 16,
  );
  static const goblinGuerreiro = Enemy(
    name: 'Goblin Guerreiro',
    sprite: 'goblin-guerreiro.webp',
    hp: 18,
  );
  static const goblinBerserker = Enemy(
    name: 'Goblin Berserker',
    sprite: 'goblin-berserker.webp',
    hp: 22,
  );
  static const goblinTank = Enemy(
    name: 'Goblin Brutamontes',
    sprite: 'goblin-tank.webp',
    hp: 30,
  );
  static const chefeGoblin = Enemy(
    name: 'Chefe Goblin',
    sprite: 'goblin-chefe.webp',
    hp: 60,
    idleRegen: 2,
  );

  final String name;

  /// Arquivo em assets/game/enemies.
  final String sprite;
  final double hp;

  /// Vida por segundo que recupera enquanto o usuário fica parado. É a
  /// condição especial dos chefes; zero nos inimigos comuns.
  final double idleRegen;

  bool get isBoss => idleRegen > 0;
}
