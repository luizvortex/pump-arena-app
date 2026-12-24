import 'dart:math';

import 'package:flutter/material.dart';

import '../../../pose/domain/exercise.dart';
import '../../../pose/presentation/widgets/exercise_figure.dart';
import '../../../ranked/presentation/mode_style.dart';

/// Mostra a regra do jogo: cada repetição golpeia, e a completa golpeia mais.
/// Passa pelos três exercícios, com uma repetição curta e uma completa de cada.
class StrikeDemo extends StatefulWidget {
  const StrikeDemo({super.key});

  @override
  State<StrikeDemo> createState() => _StrikeDemoState();
}

class _StrikeDemoState extends State<StrikeDemo>
    with SingleTickerProviderStateMixin {
  static final _reps = Exercise.values.length * 2;

  late final _loop = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 2400 * _reps),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      // Parado no golpe da repetição completa.
      _loop.value = 1.8 / _reps;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: AspectRatio(
      aspectRatio: 0.95,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/caverna-goblins.webp',
            fit: BoxFit.cover,
            color: const Color(0x66000000),
            colorBlendMode: BlendMode.darken,
          ),
          AnimatedBuilder(animation: _loop, builder: (_, _) => _scene(context)),
        ],
      ),
    ),
  );

  Widget _scene(BuildContext context) {
    final theme = Theme.of(context);
    final position = _loop.value * _reps;
    final rep = min(position.floor(), _reps - 1);
    final exercise = Exercise.values[rep ~/ 2];
    final full = rep.isOdd;
    final p = position - rep;

    // Desce e sobe até 0,7 da volta; o golpe sai ao completar.
    final move = (p / 0.7).clamp(0.0, 1.0);
    final depth = (full ? 1.0 : 0.72) * (1 - cos(move * 2 * pi)) / 2;
    final since = (p - 0.7) / 0.3;
    final hit = since > 0;
    final shake = hit ? sin(since * 30) * (1 - since) * (full ? 14 : 5) : 0.0;
    final accent = full ? const Color(0xFFFFD54A) : Colors.white;

    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          // Onde a figura deixa espaço: acima dela ou, no agachamento, à
          // frente.
          alignment: switch (exercise) {
            Exercise.pushUp => const Alignment(0, -0.96),
            Exercise.sitUp => const Alignment(0.3, -0.8),
            Exercise.squat => const Alignment(1, -0.75),
          },
          child: FractionallySizedBox(
            heightFactor: 0.5,
            child: Transform.translate(
              offset: Offset(shake, 0),
              child: Image.asset(
                'assets/game/enemies/goblin-guerreiro.webp',
                fit: BoxFit.contain,
                color: Colors.white.withValues(
                  alpha: hit ? 0.7 * pow(1 - since, 3) : 0,
                ),
                colorBlendMode: BlendMode.srcATop,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 44),
          child: Align(
            alignment: exercise == Exercise.squat
                ? Alignment.bottomLeft
                : Alignment.bottomCenter,
            child: FractionallySizedBox(
              widthFactor: exercise == Exercise.sitUp ? 0.94 : 0.8,
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: ExerciseFigure(
                  exercise,
                  color: exercise.color,
                  depth: depth,
                ),
              ),
            ),
          ),
        ),
        if (hit)
          Align(
            alignment: Alignment(0.62, -0.45 - 0.35 * since),
            child: Opacity(
              opacity: (3 * (1 - since)).clamp(0, 1),
              child: Text(
                '-${(exercise.damage * (full ? 2 : 1)).round()}',
                style: theme.textTheme.displayLarge?.copyWith(
                  fontSize: full ? 58 : 32,
                  color: accent,
                  shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: const Color(0xCC05060F),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: Text(
              '${exercise.singular.toUpperCase()}  ·  '
              '${full ? 'COMPLETO' : 'CURTO'}',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: 13,
                letterSpacing: 1.5,
                color: accent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
