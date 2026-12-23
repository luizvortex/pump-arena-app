class Enemy {
  const Enemy({required this.name, required this.sprite, required this.hp});

  static const goblinBatedor = Enemy(
    name: 'Goblin Batedor',
    sprite: 'goblin-batedor.webp',
    hp: 12,
  );

  final String name;

  /// Arquivo em assets/game/enemies.
  final String sprite;
  final double hp;
}
