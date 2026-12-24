import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../pose/data/simulated_pose_source.dart';
import '../../../pose/domain/exercise.dart';
import '../../../pose/domain/muscle.dart';
import '../../../pose/presentation/widgets/skeleton_painter.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/mode_style.dart';

/// Um modo da ranqueada: o exercício, na cor dele, e as runas que já tem.
class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.exercise,
    required this.selected,
    required this.onTap,
    this.ranked,
  });

  final Exercise exercise;

  /// Nula enquanto o servidor não responde.
  final Ranked? ranked;
  final bool selected;
  final VoidCallback onTap;

  static const _figure = 132.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = exercise.color;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? Color.lerp(AppColors.surface, color, 0.12)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? color : color.withValues(alpha: 0.35),
            width: selected ? 2 : 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _figure,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.62,
                      colors: [
                        color.withValues(alpha: selected ? 0.26 : 0.12),
                        color.withValues(alpha: 0),
                      ],
                    ),
                  ),
                  child: ClipRect(
                    child: OverflowBox(
                      maxWidth: _figure,
                      maxHeight: _figure,
                      child: CustomPaint(
                        size: const Size.square(_figure),
                        painter: SkeletonPainter(
                          frame: exerciseFrame(
                            exercise,
                            depth: 0.7,
                            aspectRatio: 1,
                          ),
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 94),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(_figure + 8, 10, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                exercise.singular.toUpperCase(),
                                style: text.displayLarge?.copyWith(
                                  fontSize: 27,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                for (final muscle in Muscle.of(exercise))
                                  muscle.label,
                              ].join(' · '),
                              style: text.bodyLarge?.copyWith(
                                fontSize: 14,
                                height: 1.3,
                              ),
                            ),
                            if (ranked case final ranked?) ...[
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  children: [
                                    GameIcon(
                                      GameSymbol.rune,
                                      size: 17,
                                      color: color,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${ranked.runes} runas · '
                                      'Andar ${ranked.floor}',
                                      style: text.labelLarge?.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        color: selected ? color : AppColors.line,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
