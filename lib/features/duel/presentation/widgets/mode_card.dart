import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../pose/data/simulated_pose_source.dart';
import '../../../pose/domain/exercise.dart';
import '../../../pose/domain/muscle.dart';
import '../../../pose/presentation/widgets/skeleton_painter.dart';

/// Um exercício para duelar.
class ModeCard extends StatelessWidget {
  const ModeCard({
    super.key,
    required this.exercise,
    required this.selected,
    required this.onTap,
  });

  final Exercise exercise;
  final bool selected;
  final VoidCallback onTap;

  static const _figure = 132.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? Color.lerp(AppColors.surface, AppColors.ice, 0.1)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.ice : AppColors.line,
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
                        AppColors.ice.withValues(alpha: selected ? 0.24 : 0.08),
                        AppColors.ice.withValues(alpha: 0),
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
                          color: selected ? AppColors.ice : AppColors.muted,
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
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        color: selected ? AppColors.ice : AppColors.line,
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
