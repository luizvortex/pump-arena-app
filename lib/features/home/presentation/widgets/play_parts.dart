import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Onde a pessoa está: linha pequena e nome grande.
class PlayTitle extends StatelessWidget {
  const PlayTitle({
    super.key,
    required this.above,
    required this.title,
    this.color = AppColors.ice,
  });

  final String above;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const shadows = [Shadow(color: AppColors.ink, blurRadius: 14)];
    return Column(
      children: [
        Text(
          above,
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            fontSize: 13,
            letterSpacing: 2,
            color: color,
            shadows: shadows,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            style: text.displayLarge?.copyWith(shadows: shadows),
          ),
        ),
      ],
    );
  }
}

/// A fileira da ação principal, com um atalho de cada lado.
class PlayActions extends StatelessWidget {
  const PlayActions({
    super.key,
    required this.left,
    required this.main,
    required this.right,
  });

  final Widget left;
  final Widget main;
  final Widget right;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 94,
    child: Row(
      children: [
        SizedBox(width: 82, height: 86, child: left),
        const SizedBox(width: 8),
        Expanded(child: main),
        const SizedBox(width: 8),
        SizedBox(width: 82, height: 86, child: right),
      ],
    ),
  );
}

class PlayCaption extends StatelessWidget {
  const PlayCaption(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    textAlign: TextAlign.center,
    style: Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontSize: 13, height: 1.35),
  );
}
