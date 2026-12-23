import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../domain/hunter_health.dart';
import 'life_bar.dart';

/// Vida do Caçador na luta.
class HunterHealthBar extends StatelessWidget {
  const HunterHealthBar({super.key, required this.health});

  final HunterHealth health;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text('SUA VIDA', style: style)),
            Text(
              '${formatDecimal(health.current)} / ${formatDecimal(health.max)}',
              style: style?.copyWith(
                color: health.isLow ? AppColors.danger : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LifeBar(
          fraction: health.current / health.max,
          colors: health.isLow
              ? const [Color(0xFFFF7A6E), Color(0xFFB3261B)]
              : const [Color(0xFF8BEAFF), Color(0xFF1597C4)],
        ),
      ],
    );
  }
}
