import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/format.dart';
import '../../../../game/enemy_game.dart';
import '../../domain/combat_engine.dart';

/// Inimigo animado, que reage a cada golpe novo em [battle].
class EnemyView extends StatefulWidget {
  const EnemyView({
    super.key,
    required this.battle,
    this.strikes = 0,
    this.mirrored = false,
    this.waiting = false,
  });

  final BattleState battle;

  /// Golpes já dados no Caçador; a cada um a mais, ele avança.
  final int strikes;

  /// Vira a arte, para dois iguais seguidos não parecerem o mesmo.
  final bool mirrored;

  /// Está em cena, mas ainda não é a vez dele.
  final bool waiting;

  @override
  State<EnemyView> createState() => _EnemyViewState();
}

class _EnemyViewState extends State<EnemyView> {
  late final _game = EnemyGame(
    sprite: widget.battle.enemy.sprite,
    mirrored: widget.mirrored,
    waiting: widget.waiting,
  );

  @override
  void didUpdateWidget(EnemyView old) {
    super.didUpdateWidget(old);
    final battle = widget.battle;
    _game
      ..healing = battle.healing
      ..waiting = widget.waiting;
    if (widget.strikes > old.strikes && !widget.waiting) _game.strike();
    if (battle.hits.length > old.battle.hits.length) {
      final hit = battle.hits.last;
      _game.hit(
        formatDecimal(hit.damage),
        critical: hit.critical,
        lethal: battle.defeated,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: GameWidget(game: _game));
}
