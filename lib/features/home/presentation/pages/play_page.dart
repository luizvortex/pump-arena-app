import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/segments.dart';
import '../../../duel/domain/duel.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../dungeon/presentation/widgets/daily_portal_card.dart';
import '../../../friends/domain/friend_hall.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../missions/domain/day_log.dart';
import '../../../pose/domain/exercise.dart';
import '../../../progress/domain/progress.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../widgets/campaign_panel.dart';
import '../widgets/player_header.dart';
import '../widgets/ranked_panel.dart';

/// Centro do app: a história pelos portais ou a torre contra rivais.
class PlayPage extends StatelessWidget {
  const PlayPage({
    super.key,
    required this.hunter,
    required this.progress,
    required this.rankedMode,
    required this.onMode,
    required this.exercise,
    required this.onExercise,
    required this.onDuel,
    required this.onHunter,
    required this.onMissions,
    required this.onSettings,
    required this.online,
    required this.onTowerRetry,
    this.towers,
    this.towerError,
    this.onAccount,
    this.friends,
    this.onFriends,
    this.now = DateTime.now,
  });

  final Hunter hunter;
  final Progress progress;

  /// Falso na campanha.
  final bool rankedMode;
  final ValueChanged<bool> onMode;

  /// Exercício do próximo duelo.
  final Exercise exercise;
  final ValueChanged<Exercise> onExercise;
  final VoidCallback onDuel;
  final VoidCallback onHunter;
  final VoidCallback onMissions;
  final VoidCallback onSettings;

  /// Nulo enquanto o app não tem servidor.
  final VoidCallback? onAccount;

  /// Amigos e convites; nulos enquanto o app não tem servidor.
  final FriendHall? friends;
  final VoidCallback? onFriends;

  /// Existe servidor de duelos.
  final bool online;

  /// A torre ranqueada; nula sem conta ou enquanto não chega.
  final DuelRecord? towers;
  final DuelError? towerError;
  final VoidCallback onTowerRetry;
  final DateTime Function() now;

  void _menu(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    builder: (sheet) {
      Widget entry(IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: AppColors.ice),
        title: Text(label, style: Theme.of(sheet).textTheme.labelLarge),
        onTap: () {
          Navigator.of(sheet).pop();
          onTap();
        },
      );
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onAccount case final open?)
                entry(Icons.cloud_outlined, 'Conta', open),
              entry(Icons.settings_outlined, 'Configurações', onSettings),
              if (kDebugMode && !kIsWeb)
                entry(
                  Icons.play_circle_outline,
                  'Ver demonstração sem câmera',
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PortalsPage(demo: true),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final top = Column(
      children: [
        PlayerHeader(
          hunter: hunter,
          progress: progress,
          runes: rankedMode ? (towers?[exercise])?.runes : null,
          runeColor: exercise.color,
          onTap: onHunter,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Segments(
                labels: const ['Campanha', 'Ranqueada'],
                selected: rankedMode ? 1 : 0,
                onChanged: (i) => onMode(i == 1),
              ),
            ),
            const SizedBox(width: 8),
            _Square(
              Icons.leaderboard_outlined,
              'Classificação',
              () => SampleNotice.tell(context),
            ),
            const SizedBox(width: 8),
            _Square(Icons.menu, 'Mais opções', () => _menu(context)),
          ],
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, area) {
        final frame = PlayFrame(
          top: top,
          // O meio cresce com a tela; o resto tem altura própria.
          // Com os amigos, cabem dois botões de um lado.
          stageHeight: (area.maxHeight - 510)
              .clamp(friends == null ? 190 : 250, 340)
              .toDouble(),
          minHeight: max(0, area.maxHeight),
          left: switch (friends) {
            null => const _DailyPortalButton(),
            final hall => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _DailyPortalButton(),
                const SizedBox(height: 8),
                _FriendsButton(hall, onTap: onFriends),
              ],
            ),
          },
          right: _ChestButton(progress.day(now()), onTap: onMissions),
        );
        return rankedMode
            ? RankedPanel(
                frame: frame,
                towers: towers,
                online: online,
                error: towerError,
                onRetry: onTowerRetry,
                onSignIn: onAccount,
                exercise: exercise,
                onExercise: onExercise,
                onDuel: onDuel,
              )
            : CampaignPanel(frame: frame);
      },
    );
  }
}

/// O que os dois modos têm em comum, e onde cada parte fica.
class PlayFrame {
  const PlayFrame({
    required this.top,
    required this.stageHeight,
    required this.minHeight,
    required this.left,
    required this.right,
  });

  final Widget top;
  final double stageHeight;
  final double minHeight;
  final Widget left;
  final Widget right;

  Widget build(
    BuildContext context, {
    required Widget background,
    required List<Widget> bottom,
    Widget? stage,
  }) => Stack(
    children: [
      Positioned.fill(child: ExcludeSemantics(child: background)),
      const Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.04, 0.24, 0.46, 0.68, 1],
                colors: [
                  AppColors.ink,
                  Color(0x3307090F),
                  Color(0x2207090F),
                  Color(0xEE07090F),
                  AppColors.ink,
                ],
              ),
            ),
          ),
        ),
      ),
      SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minHeight,
            minWidth: double.infinity,
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 480,
                  minHeight: max(
                    0,
                    minHeight - MediaQuery.paddingOf(context).vertical,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      top,
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: SizedBox(
                          height: stageHeight,
                          child: Stack(
                            children: [
                              if (stage != null) Positioned.fill(child: stage),
                              Align(alignment: Alignment.topLeft, child: left),
                              Align(
                                alignment: Alignment.topRight,
                                child: right,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Column(children: bottom),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Square extends StatelessWidget {
  const _Square(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: GameKey(
      onTap: onTap,
      label: label,
      radius: 12,
      depth: 4,
      border: AppColors.line,
      child: Center(child: Icon(icon, size: 23, color: AppColors.text)),
    ),
  );
}

/// Atalho redondo ao lado do cenário.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.count = 0,
  });

  final Widget icon;
  final String title;
  final String detail;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const shadow = [Shadow(color: AppColors.ink, blurRadius: 6)];
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 74,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountBadge(
                  count,
                  child: Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [AppColors.chosen, AppColors.surface],
                      ),
                      border: Border.all(
                        color: onTap == null ? AppColors.line : AppColors.ice,
                        width: 2,
                      ),
                    ),
                    child: icon,
                  ),
                ),
                const SizedBox(height: 5),
                // As ilhas largas passam por trás: sem fundo, o texto some.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: text.labelLarge?.copyWith(
                            fontSize: 12,
                            height: 1.2,
                            shadows: shadow,
                          ),
                        ),
                        Text(
                          detail,
                          textAlign: TextAlign.center,
                          style: text.bodyLarge?.copyWith(
                            fontSize: 12,
                            height: 1.3,
                            color: AppColors.text,
                            shadows: shadow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyPortalButton extends StatelessWidget {
  const _DailyPortalButton();

  @override
  Widget build(BuildContext context) => DailyPortalWatcher(
    builder: (context, now) {
      final closed = now.defeated != null && now.open == null;
      return _RoundButton(
        icon: GameIcon(
          GameSymbol.portal,
          size: 36,
          color: closed ? AppColors.muted : AppColors.danger,
        ),
        title: 'Portal do dia',
        detail: closed
            ? 'Fechado'
            : now.left.inHours >= 1
            ? '${now.left.inHours} h'
            : '${now.left.inMinutes + 1} min',
        count: now.open == null ? 0 : 1,
        onTap: now.open,
      );
    },
  );
}

class _FriendsButton extends StatelessWidget {
  const _FriendsButton(this.hall, {required this.onTap});

  final FriendHall hall;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: hall,
    builder: (context, _) {
      final online = hall.pulse.online;
      return _RoundButton(
        icon: const Icon(Icons.group, size: 32, color: AppColors.ice),
        title: 'Amigos',
        detail: online == 0 ? '1x1 e 2x2' : '$online online',
        count: hall.pulse.requests,
        onTap: onTap,
      );
    },
  );
}

/// O baú que as missões do dia abrem.
class _ChestButton extends StatelessWidget {
  const _ChestButton(this.day, {required this.onTap});

  final DayLog day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _RoundButton(
    icon: const GameIcon(GameSymbol.chest, size: 36),
    title: 'Baú do dia',
    detail: day.chestOpen
        ? 'Aberto'
        : '${day.chestCount} de ${DayLog.chestGoal}',
    onTap: onTap,
  );
}
