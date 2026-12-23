import 'package:flutter/material.dart';

import '../../domain/dungeon_run.dart';

/// Apresentação da sala, em tela cheia, entre uma luta e outra.
class RoomIntro extends StatelessWidget {
  const RoomIntro({super.key, required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final enemy = run.room.enemy;
    final accent = enemy.isBoss
        ? const Color(0xFFFF5A36)
        : theme.colorScheme.secondary;

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          enemy.isBoss
              ? 'SALA DO CHEFE'
              : 'SALA ${run.roomIndex + 1} DE ${run.dungeon.rooms.length}',
          style: theme.textTheme.labelLarge?.copyWith(
            color: accent,
            fontSize: 18,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          enemy.name.toUpperCase(),
          textAlign: TextAlign.center,
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: 38,
            height: 1.15,
            shadows: [Shadow(color: accent, blurRadius: 24)],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          enemy.isBoss
              ? 'Não pare por mais de 5 segundos:\nele recupera vida.'
              : 'Volte para a posição de flexão',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            height: 1.35,
          ),
        ),
      ],
    );
    final sprite = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Transform.translate(
        offset: Offset(0, 40 * (1 - t)),
        child: Opacity(opacity: t, child: child),
      ),
      child: Image.asset('assets/game/enemies/${enemy.sprite}'),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/game/scenes/${run.room.scene}', fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.45, 0.72],
              colors: [Color(0x99121212), Color(0x40121212), Color(0xF2121212)],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Flex(
              direction: landscape ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(flex: 3, child: sprite),
                const SizedBox(width: 24, height: 24),
                Expanded(
                  flex: 2,
                  child: Center(
                    child: FittedBox(fit: BoxFit.scaleDown, child: text),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
