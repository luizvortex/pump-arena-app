import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cartão liso sobre o fundo escuro.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.border,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color? border;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: border == null ? null : Border.all(color: border!, width: 1.5),
    ),
    child: child,
  );
}

/// Quadrado com um ícone, no começo de uma linha.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.color = AppColors.ice,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppColors.raised,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: size * 0.55),
  );
}
