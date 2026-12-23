import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../../missions/presentation/widgets/mission_row.dart';
import '../widgets/current_portal.dart';
import '../widgets/main_menu.dart';
import '../widgets/tab_scaffold.dart';

/// O que fazer hoje: portal, missões e sequência.
class StartPage extends StatelessWidget {
  const StartPage({super.key, required this.hunter, required this.onOpen});

  final Hunter hunter;
  final ValueChanged<MainTab> onOpen;

  @override
  Widget build(BuildContext context) => TabBody(
    children: [
      _header(context),
      const SizedBox(height: 18),
      const CurrentPortal(),
      SectionTitle(
        'Missões de hoje',
        trailing: TextButton(
          onPressed: () => onOpen(MainTab.missions),
          child: const Text(
            'Ver todas',
            style: TextStyle(fontSize: 14, color: AppColors.ice),
          ),
        ),
      ),
      for (final mission in [
        Sample.workout(hunter.hunterClass),
        ...Sample.routine.take(2),
      ])
        MissionRow(mission),
      const SizedBox(height: 22),
      _Week(goal: hunter.daysPerWeek),
      const SizedBox(height: 16),
      const SampleNotice(),
      if (kDebugMode && !kIsWeb)
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PortalsPage(demo: true),
            ),
          ),
          child: const Text(
            'Ver demonstração sem câmera',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
    ],
  );

  Widget _header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Abrir perfil',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => onOpen(MainTab.profile),
            child: AvatarView(
              avatar: hunter.avatar,
              size: 56,
              radius: 16,
              accent: hunter.hunterClass.color,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hunter.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge?.copyWith(fontSize: 18),
              ),
              Text(
                '${hunter.hunterClass.label} · Nível ${Sample.level}',
                style: text.bodyLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 5),
              const Meter(Sample.xp / Sample.levelXp, height: 5),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const GoldChip(),
      ],
    );
  }
}

/// Dias treinados na semana.
class _Week extends StatelessWidget {
  const _Week({required this.goal});

  final int goal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_outlined,
                color: AppColors.fire,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${Sample.streak} dias seguidos',
                  style: text.labelLarge?.copyWith(fontSize: 15),
                ),
              ),
              Expanded(
                child: Text(
                  'meta: $goal na semana',
                  textAlign: TextAlign.right,
                  style: small,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final (i, day) in 'STQQSSD'.split('').indexed)
                  Expanded(
                    child: Column(
                      children: [
                        Text(day, style: small),
                        const SizedBox(height: 6),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Sample.trained[i]
                                ? AppColors.fire
                                : i == Sample.today
                                ? null
                                : AppColors.raised,
                            border: i == Sample.today
                                ? Border.all(color: AppColors.ice, width: 2)
                                : null,
                          ),
                          child: Sample.trained[i]
                              ? const Icon(
                                  Icons.check,
                                  size: 18,
                                  color: AppColors.ink,
                                )
                              : null,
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
