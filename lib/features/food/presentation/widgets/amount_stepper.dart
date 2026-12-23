import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Valor com botões de menos e mais.
class AmountStepper extends StatelessWidget {
  const AmountStepper({
    super.key,
    required this.name,
    required this.value,
    required this.onLess,
    required this.onMore,
  });

  /// O que está sendo ajustado, para leitores de tela.
  final String name;
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Menos $name',
        onPressed: onLess,
        icon: const Icon(Icons.remove),
        color: AppColors.muted,
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 34),
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ),
      IconButton(
        tooltip: 'Mais $name',
        onPressed: onMore,
        icon: const Icon(Icons.add),
        color: AppColors.ice,
      ),
    ],
  );
}
