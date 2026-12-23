import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Barra de vida com um rastro claro, que mostra quanto o último golpe tirou.
class LifeBar extends StatelessWidget {
  const LifeBar({super.key, required this.fraction, required this.colors});

  final double fraction;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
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
        _Fill(
          fraction: fraction,
          duration: const Duration(milliseconds: 1100),
          colors: const [Color(0xFFFFE9B0), Color(0xFFFFE9B0)],
        ),
        _Fill(
          fraction: fraction,
          duration: const Duration(milliseconds: 150),
          colors: colors,
        ),
      ],
    ),
  );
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
