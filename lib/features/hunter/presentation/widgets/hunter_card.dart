import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../rank/domain/rank.dart';
import '../../domain/hunter.dart';
import 'avatar_view.dart';
import 'class_emblem.dart';

/// Carta do Caçador. Não mostra peso, altura nem idade.
class HunterCard extends StatelessWidget {
  const HunterCard({super.key, required this.hunter, this.rank});

  final Hunter hunter;

  /// Nulo antes da revelação.
  final Rank? rank;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hunterClass = hunter.hunterClass;
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hunterClass.color, width: 2),
        boxShadow: [
          BoxShadow(
            color: hunterClass.color.withValues(alpha: 0.28),
            blurRadius: 32,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (_, constraints) => SizedBox(
              height: constraints.maxWidth * 0.8,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: constraints.maxWidth,
                  child: AvatarView(
                    avatar: hunter.avatar,
                    size: constraints.maxWidth,
                    accent: hunterClass.color,
                    radius: 0,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    ClassEmblem(hunterClass: hunterClass, size: 46),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WholeWords(
                            child: Text(
                              hunter.name.toUpperCase(),
                              style: text.displayLarge?.copyWith(fontSize: 34),
                            ),
                          ),
                          Text(
                            hunterClass.label,
                            style: text.labelLarge?.copyWith(
                              color: hunterClass.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final (label, value) in [
                  ('Rank', rank?.letter ?? 'Ainda não revelado'),
                  (
                    'Especialidade',
                    '${hunterClass.specialty.singular[0].toUpperCase()}'
                        '${hunterClass.specialty.singular.substring(1)}',
                  ),
                  ('Meta', hunter.goal.label),
                  ('Ritmo', '${hunter.daysPerWeek} dias por semana'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: text.bodyLarge?.copyWith(fontSize: 15),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: WholeWords(
                            child: Text(
                              value,
                              textAlign: TextAlign.right,
                              style: text.labelLarge?.copyWith(
                                fontSize: 15,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
