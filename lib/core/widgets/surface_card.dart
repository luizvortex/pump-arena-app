import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'whole_words.dart';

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

/// Linha que abre outra tela: ícone, nome e uma frase.
class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.color = AppColors.ice,
    this.oneLine = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final VoidCallback onTap;

  /// Corta o nome que não cabe, como um e-mail comprido.
  final bool oneLine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = Text(
      title,
      maxLines: oneLine ? 1 : null,
      overflow: oneLine ? TextOverflow.ellipsis : null,
      style: text.labelLarge?.copyWith(fontSize: 15),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconTile(icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (oneLine) name else WholeWords(child: name),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        style: text.bodyLarge?.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
