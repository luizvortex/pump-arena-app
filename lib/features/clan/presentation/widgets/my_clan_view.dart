import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/segments.dart';
import '../../domain/clan.dart';
import '../../domain/clan_hall.dart';
import '../pages/clan_settings_page.dart';
import 'clan_parts.dart';
import 'crest_view.dart';
import 'members_section.dart';
import 'rift_section.dart';
import 'wall_section.dart';
import 'war_section.dart';

/// O meu clã: a Fenda, quem faz parte e o mural.
class MyClanView extends StatefulWidget {
  const MyClanView({
    super.key,
    required this.hall,
    required this.clan,
    required this.me,
    required this.onTrain,
    required this.onRetry,
  });

  final ClanHall hall;
  final Clan clan;
  final ClanMe me;
  final VoidCallback onTrain;
  final VoidCallback onRetry;

  @override
  State<MyClanView> createState() => _MyClanViewState();
}

class _MyClanViewState extends State<MyClanView> {
  static const _sections = ['Fenda', 'Guerra', 'Membros', 'Mural'];
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final MyClanView(:hall, :clan, :me) = widget;
    final size = MediaQuery.sizeOf(context);
    // Deitado, a Fenda divide a tela ao meio.
    final wide = _section == 0 && size.width > size.height && size.width >= 700;
    return Stack(
      children: [
        Positioned.fill(
          child: ClanBackdrop(
            '1-fenda.webp',
            strength: _section <= 1 ? 0.9 : 0.4,
          ),
        ),
        RefreshIndicator(
          onRefresh: () async {
            await hall.refresh();
            await hall.refreshWar();
          },
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: LayoutBuilder(
            builder: (context, area) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: area.maxHeight),
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 900 : 480),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          14,
                          12,
                          14,
                          MediaQuery.paddingOf(context).bottom + 16,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Header(hall: hall, clan: clan, me: me),
                            const SizedBox(height: 10),
                            Segments(
                              labels: _sections,
                              selected: _section,
                              onChanged: (i) {
                                setState(() => _section = i);
                                if (i == 1) unawaited(hall.refreshWar());
                              },
                            ),
                            if (hall.error case final error?)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: TextButton(
                                  onPressed: widget.onRetry,
                                  child: Text(
                                    '${error.message} Tocar para atualizar.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                            if (clan.requests.isNotEmpty && _section != 2)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: _RequestNotice(
                                  clan.requests.length,
                                  onTap: () => setState(() => _section = 2),
                                ),
                              ),
                            switch (_section) {
                              0 => RiftSection(
                                clan: clan,
                                me: me,
                                wide: wide,
                                onTrain: widget.onTrain,
                              ),
                              1 => WarSection(
                                hall: hall,
                                role: me.role,
                                members: clan.brief.count,
                                onTrain: widget.onTrain,
                              ),
                              2 => MembersSection(
                                hall: hall,
                                clan: clan,
                                me: me,
                              ),
                              _ => WallSection(hall: hall, clan: clan, me: me),
                            },
                          ],
                        ),
                      ),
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
}

/// Brasão, nome, nível e os ajustes.
class _Header extends StatelessWidget {
  const _Header({required this.hall, required this.clan, required this.me});

  final ClanHall hall;
  final Clan clan;
  final ClanMe me;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final brief = clan.brief;
    final next = clan.toNext;
    void settings() => unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ClanSettingsPage(hall: hall)),
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Row(
        children: [
          SizedBox(
            width: 88,
            height: 86,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CrestView(brief.crest, size: 84),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: LevelSeal(brief.level, size: 32),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    brief.name,
                    style: text.displayLarge?.copyWith(
                      fontSize: 32,
                      shadows: const [
                        Shadow(color: AppColors.ink, blurRadius: 10),
                      ],
                    ),
                  ),
                ),
                Wrap(
                  spacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ClanTag(brief.tag),
                    ClanFact.icon(
                      Icons.groups,
                      label: '${brief.count}/${brief.max}',
                      semantics: '${brief.count} de ${brief.max} membros',
                      color: AppColors.text,
                    ),
                  ],
                ),
                Semantics(
                  label: next == null
                      ? 'Nível máximo'
                      : 'Experiência do clã: ${next.now} de ${next.needed}',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Expanded(
                        child: Meter(
                          next == null ? 1 : next.now / next.needed,
                          color: AppColors.gold,
                          height: 8,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        next == null
                            ? 'nível máximo'
                            : '${next.now}/${next.needed}',
                        style: text.labelLarge?.copyWith(
                          fontSize: 12,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox.square(
            dimension: 48,
            child: GameKey(
              onTap: settings,
              label: 'Ajustes do clã',
              radius: 12,
              depth: 4,
              border: AppColors.line,
              child: const Center(
                child: Icon(Icons.settings_outlined, color: AppColors.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestNotice extends StatelessWidget {
  const _RequestNotice(this.count, {required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: ClanPanel(
      color: AppColors.gold,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.how_to_reg, color: AppColors.gold, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              count == 1
                  ? '1 Caçador quer entrar no clã'
                  : '$count Caçadores querem entrar no clã',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontSize: 14),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.gold),
        ],
      ),
    ),
  );
}
