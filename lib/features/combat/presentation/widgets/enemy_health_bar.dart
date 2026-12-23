import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/combat_engine.dart';

class EnemyHealthBar extends StatelessWidget {
  const EnemyHealthBar({super.key, required this.battle});

  final BattleState battle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const shadow = [Shadow(color: Colors.black, blurRadius: 6)];
    final fraction = battle.hp / battle.enemy.hp;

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
        Container(
          height: 18,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xD907090F),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: AppColors.line, width: 1.5),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // O rastro claro mostra quanto o último golpe tirou.
              _Fill(
                fraction: fraction,
                duration: const Duration(milliseconds: 1100),
                colors: const [Color(0xFFFFE9B0), Color(0xFFFFE9B0)],
              ),
              _Fill(
                fraction: fraction,
                duration: const Duration(milliseconds: 150),
                colors: battle.healing
                    ? const [Color(0xFF8BE04E), Color(0xFF2F8F1D)]
                    : const [Color(0xFFFF5A36), Color(0xFFA31207)],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Fill extends StatelessWidget {
  const _Fill({
    required this.fraction,
    required this.duration,
    required this.colors,
  });

  final double fraction;
  final Duration duration;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => AnimatedFractionallySizedBox(
    duration: duration,
    curve: Curves.easeInOutCubic,
    alignment: Alignment.centerLeft,
    widthFactor: fraction,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
    ),
  );
}
