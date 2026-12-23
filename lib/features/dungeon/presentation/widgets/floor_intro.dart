import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/dungeon_run.dart';

/// Apresentação em tela cheia do andar ou do chefe. O andar não revela o que
/// espera lá dentro.
class FloorIntro extends StatelessWidget {
  const FloorIntro({super.key, required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset('assets/game/scenes/${run.floor.scene}', fit: BoxFit.cover),
      if (run.enemy.isBoss) _Boss(run: run) else _Floor(run: run),
    ],
  );
}

class _Floor extends StatelessWidget {
  const _Floor({required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rule = run.dungeon.rule;
    final glow = rule == null ? theme.colorScheme.secondary : AppColors.danger;
    return ColoredBox(
      color: const Color(0x99121212),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          // As linhas se abrem a partir do centro e o nome surge entre elas.
          builder: (_, t, _) {
            final line = FractionallySizedBox(
              widthFactor: t * 0.8,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: glow, blurRadius: 12)],
                ),
              ),
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                line,
                const SizedBox(height: 20),
                Opacity(
                  opacity: t,
                  child: Text(
                    rule?.title.toUpperCase() ?? 'ANDAR ${run.floorIndex + 1}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: rule == null ? 58 : 44,
                      height: 1.2,
                      letterSpacing: (rule == null ? 4 : 1) + 10 * (1 - t),
                      shadows: [Shadow(color: glow, blurRadius: 28)],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                line,
                const SizedBox(height: 28),
                if (rule != null) ...[
                  Opacity(
                    opacity: t,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        rule.description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 20,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Opacity(
                  opacity: t,
                  child: Text(
                    run.battle.exercise.positionHint,
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Boss extends StatelessWidget {
  const _Boss({required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF5A36);
    final theme = Theme.of(context);
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'CHEFE DO ANDAR',
          style: theme.textTheme.labelLarge?.copyWith(
            color: accent,
            fontSize: 18,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          run.enemy.name.toUpperCase(),
          textAlign: TextAlign.center,
          style: theme.textTheme.displayLarge?.copyWith(
            fontSize: 38,
            height: 1.15,
            shadows: const [Shadow(color: accent, blurRadius: 24)],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          [
            'Não pare por mais de 5 segundos:\nele ataca e recupera vida.',
            ?switch (run.enemy.exercises) {
              [_, final next] => 'No meio da luta, mude para ${next.singular}.',
              [final a, final b, final c] =>
                'Cada parte da vida pede um exercício:\n'
                    '${a.singular}, ${b.singular} e ${c.singular}.',
              _ => null,
            },
          ].join('\n\n'),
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
      child: Image.asset('assets/game/enemies/${run.enemy.sprite}'),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.45, 0.72],
          colors: [Color(0x99121212), Color(0x40121212), Color(0xF2121212)],
        ),
      ),
      child: SafeArea(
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
    );
  }
}
