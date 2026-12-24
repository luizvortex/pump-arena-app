import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../dungeon/presentation/widgets/daily_portal_card.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/avatar_layers.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../../missions/domain/mission.dart';
import '../../../missions/presentation/widgets/mission_row.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/held_xp_card.dart';
import '../../../rank/presentation/widgets/first_missions_card.dart';
import '../widgets/current_portal.dart';
import '../widgets/main_menu.dart';
import '../widgets/tab_scaffold.dart';

/// O que fazer hoje: portal, missões e sequência.
class StartPage extends StatelessWidget {
  const StartPage({
    super.key,
    required this.hunter,
    required this.progress,
    required this.onOpen,
  });

  final Hunter hunter;
  final Progress progress;
  final ValueChanged<MainTab> onOpen;

  @override
  Widget build(BuildContext context) => TabBody(
    children: [
      _header(context),
      const SizedBox(height: 18),
      const CurrentPortal(),
      const SizedBox(height: 14),
      const DailyPortalCard(),
      if (progress.rank == null) ...[
        const SizedBox(height: 14),
        FirstMissionsCard(progress, onOpen: () => onOpen(MainTab.missions)),
      ],
      if (progress.heldXp > 0) ...[
        const SizedBox(height: 14),
        HeldXpCard(progress, onTrain: () => onOpen(MainTab.portals)),
      ],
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
      for (final mission in _next(DateTime.now())) MissionRow(mission),
      const SizedBox(height: 22),
      _Week(goal: hunter.daysPerWeek, progress: progress),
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

  /// Três missões, com as que faltam na frente.
  Iterable<Mission> _next(DateTime now) {
    final missions = Mission.daily(progress, hunter, now);
    return [
      ...missions.where((m) => !m.complete),
      ...missions.where((m) => m.complete),
    ].take(3);
  }

  Widget _header(BuildContext context) {
    final level = progress.level;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Abrir perfil',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => onOpen(MainTab.hunter),
            child: AvatarView(
              avatar: hunter.avatar,
              size: 56,
              radius: 16,
              zoom: AvatarLayers.closeUp,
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
                [
                  hunter.hunterClass.label,
                  if (progress.rank case final rank?) 'Rank ${rank.letter}',
                  'Nível ${level.number}',
                ].join(' · '),
                style: text.bodyLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 5),
              Meter(level.xp / level.needed, height: 5),
            ],
          ),
        ),
        const SizedBox(width: 12),
        GoldChip(progress.gold),
      ],
    );
  }
}

/// Dias treinados na semana.
class _Week extends StatelessWidget {
  const _Week({required this.goal, required this.progress});

  final int goal;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    final now = DateTime.now();
    final today = now.weekday - 1;
    final trained = progress.trainedThisWeek(now);
    final streak = progress.streak(now, daysPerWeek: goal);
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
                flex: 3,
                child: Text(switch (streak) {
                  0 => 'Comece a sequência',
                  1 => 'Sequência: 1 treino',
                  _ => 'Sequência: $streak treinos',
                }, style: text.labelLarge?.copyWith(fontSize: 15)),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${trained.length} de $goal na semana',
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
                            color: trained.contains(i)
                                ? AppColors.fire
                                : i == today
                                ? null
                                : AppColors.raised,
                            border: i == today
                                ? Border.all(color: AppColors.ice, width: 2)
                                : null,
                          ),
                          child: trained.contains(i)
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
