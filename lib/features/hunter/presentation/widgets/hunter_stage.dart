import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../combat/domain/hunter_health.dart';
import '../../../items/domain/item.dart';
import '../../../items/presentation/widgets/item_tile.dart';
import '../../../progress/domain/attribute_effect.dart';
import '../../../progress/domain/progress.dart';
import '../../../rank/domain/first_mission.dart';
import '../../../rank/presentation/widgets/rank_emblem.dart';
import '../../domain/hunter.dart';
import 'hunter_figure.dart';

/// O Caçador no centro, com o que vale na luta em cima, o equipamento dos
/// lados e o nível embaixo.
class HunterStage extends StatelessWidget {
  const HunterStage({super.key, required this.hunter, required this.progress});

  final Hunter hunter;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        _stats(text),
        const SizedBox(height: 18),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            hunter.name.toUpperCase(),
            style: text.displayLarge?.copyWith(fontSize: 38),
          ),
        ),
        Text(
          hunter.hunterClass.label,
          style: text.labelLarge?.copyWith(color: hunter.hunterClass.color),
        ),
        Text(
          hunter.hunterClass.bonus,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final slot = (constraints.maxWidth * 0.2).clamp(56.0, 84.0);
            Widget column(List<ItemSlot> slots) => Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final s in slots)
                  SizedBox(
                    width: slot,
                    child: ItemTile(slot: s, item: Sample.equipped[s]),
                  ),
              ],
            );
            return SizedBox(
              height:
                  (constraints.maxWidth - 2 * slot) / HunterFigure.aspectRatio,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  column(const [
                    ItemSlot.helmet,
                    ItemSlot.armor,
                    ItemSlot.weapon,
                  ]),
                  Expanded(
                    child: HunterFigure(
                      avatar: hunter.avatar,
                      accent: hunter.hunterClass.color,
                      armed: Sample.equipped.containsKey(ItemSlot.weapon),
                    ),
                  ),
                  column(const [
                    ItemSlot.gloves,
                    ItemSlot.ring,
                    ItemSlot.boots,
                  ]),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        _level(text),
      ],
    );
  }

  Widget _stats(TextTheme text) {
    final power = AttributeEffect.of(progress);
    String number(double value) =>
        value.toStringAsFixed(1).replaceAll('.', ',').replaceAll(',0', '');
    String percent(double value) => '+${number(value * 100)}%';
    return Row(
      children: [
        for (final (icon, value, label) in [
          (Icons.favorite, number(HunterHealth.full(power).max), 'Vida'),
          (Icons.flash_on, percent(power.damageBonus), 'Dano'),
          (Icons.shield, percent(power.defense), 'Defesa'),
          (Icons.gps_fixed, percent(power.critBonus), 'Crítico'),
        ])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Icon(icon, size: 22, color: AppColors.ice),
                    const SizedBox(width: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          value,
                          style: text.labelLarge?.copyWith(
                            fontSize: 15,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          label,
                          style: text.bodyLarge?.copyWith(
                            fontSize: 12,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _level(TextTheme text) {
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    final level = progress.level;
    final rank = progress.rank;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
      decoration: ShapeDecoration(
        color: AppColors.surface,
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          RankEmblem(rank, size: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  // Com letra grande, um embaixo do outro.
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      Text('Nível ${level.number}', style: text.labelLarge),
                      Text('${level.xp} de ${level.needed} XP', style: small),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Meter(level.xp / level.needed),
                const SizedBox(height: 7),
                Text(switch (rank) {
                  null =>
                    'Rank oculto · ${FirstMission.countDone(progress)} '
                        'de ${FirstMission.values.length} missões',
                  _ when rank.next == null => 'Rank ${rank.letter}',
                  _ =>
                    'Rank ${rank.letter} · ${rank.next!.letter} no nível '
                        '${rank.next!.level}',
                }, style: small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
