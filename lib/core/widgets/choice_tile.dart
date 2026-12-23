import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Opção que se marca com um toque.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
  });

  /// Opção com título e explicação.
  ChoiceTile.text({
    Key? key,
    required String title,
    required String detail,
    required bool selected,
    required VoidCallback? onTap,
  }) : this(
         key: key,
         selected: selected,
         onTap: onTap,
         child: _TitleAndDetail(title, detail),
       );

  final bool selected;

  /// Nulo quando a opção não se aplica.
  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                AppColors.ice.withValues(alpha: 0.16),
                AppColors.surface,
              )
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.ice : AppColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    ),
  );
}

class _TitleAndDetail extends StatelessWidget {
  const _TitleAndDetail(this.title, this.detail);

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.labelLarge),
        const SizedBox(height: 2),
        Text(detail, style: text.bodyLarge?.copyWith(fontSize: 14)),
      ],
    );
  }
}
