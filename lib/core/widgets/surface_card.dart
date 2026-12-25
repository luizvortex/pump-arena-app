import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Cartão liso sobre o fundo escuro.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.border = AppColors.line,
    this.prize = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color border;

  /// Prêmio para receber: borda e brilho em ouro.
  final bool prize;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: prize ? null : AppColors.surface,
      gradient: prize
          ? const LinearGradient(colors: [Color(0xFF2E2816), AppColors.surface])
          : null,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: prize ? AppColors.gold : border,
        width: prize ? 1.5 : 1,
      ),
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
