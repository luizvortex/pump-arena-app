class Enemy {
  const Enemy({
    required this.name,
    required this.sprite,
    required this.hp,
    this.idleRegen = 0,
  });

  static const goblinBatedor = Enemy(
    name: 'Goblin Batedor',
    sprite: 'goblin-batedor.webp',
    hp: 12,
  );
  static const goblinGuerreiro = Enemy(
    name: 'Goblin Guerreiro',
    sprite: 'goblin-guerreiro.webp',
    hp: 18,
  );
  static const chefeGoblin = Enemy(
    name: 'Chefe Goblin',
    sprite: 'goblin-chefe.webp',
    hp: 40,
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
