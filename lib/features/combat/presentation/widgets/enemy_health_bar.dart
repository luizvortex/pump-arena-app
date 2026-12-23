import 'package:flutter/material.dart';

import '../../../../core/utils/format.dart';
import '../../domain/combat_engine.dart';
import 'life_bar.dart';

class EnemyHealthBar extends StatelessWidget {
  const EnemyHealthBar({super.key, required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const shadow = [Shadow(color: Colors.black, blurRadius: 6)];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                battle.enemy.name.toUpperCase(),
                style: theme.textTheme.displayLarge?.copyWith(
                  fontSize: 18,
                  letterSpacing: 1.5,
                  shadows: shadow,
                ),
              ),
            ),
            Text(
              '${formatDecimal(battle.hp)} / ${formatDecimal(battle.enemy.hp)}',
              style: theme.textTheme.labelLarge?.copyWith(shadows: shadow),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LifeBar(
          fraction: battle.hp / battle.enemy.hp,
          colors: battle.healing
              ? const [Color(0xFF8BE04E), Color(0xFF2F8F1D)]
              : const [Color(0xFFFF5A36), Color(0xFFA31207)],
        ),
      ],
    );
  }
}
