import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../dungeon/data/dungeon_progress_store.dart';
import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/domain/dungeon_progress.dart';
import '../../../dungeon/presentation/pages/dungeon_opening_page.dart';
import '../../../dungeon/presentation/pages/dungeon_page.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../dungeon/presentation/widgets/portal_frame.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../pages/play_page.dart';
import 'play_parts.dart';

/// A história, portal por portal. Não mostra inimigos: o que há nos andares
/// é surpresa.
class CampaignPanel extends StatefulWidget {
  const CampaignPanel({super.key, required this.frame});

  final PlayFrame frame;

  @override
  State<CampaignPanel> createState() => _CampaignPanelState();
}

class _CampaignPanelState extends State<CampaignPanel> {
  final _store = DungeonProgressStore();
  Map<Dungeon, DungeonProgress> _progress = const {};

  /// Portal que a pessoa foi ver; nulo segue o atual.
  int? _chosen;

  @override
  void initState() {
    super.initState();
    DungeonProgressStore.saves.addListener(_load);
    unawaited(_load());
  }

  @override
  void dispose() {
    DungeonProgressStore.saves.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final progress = {
      for (final dungeon in Dungeon.all) dungeon: await _store.load(dungeon),
    };
    if (mounted) setState(() => _progress = progress);
  }

  DungeonProgress _of(Dungeon dungeon) =>
      _progress[dungeon] ?? const DungeonProgress();

  /// O primeiro que falta conquistar; com todos conquistados, o último.
  int get _current {
    final next = Dungeon.all.indexWhere((d) => !_of(d).conquers(d));
    return next < 0 ? Dungeon.all.length - 1 : next;
  }

  void _show(int index) {
    if (index < 0 || index >= Dungeon.all.length) return;
    setState(() => _chosen = index);
  }

  void _push(Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
  );

  @override
  Widget build(BuildContext context) {
    final index = _chosen ?? _current;
    final dungeon = Dungeon.all[index];
    final progress = _of(dungeon);
    final floors = dungeon.floors.length;
    final conquered = progress.conquers(dungeon);
    final required = dungeon.requires;
    final open = required == null || _of(required).conquers(required);
    final started =
        progress.cleared > 0 || progress.defeated.values.any((n) => n > 0);
    final exercise = dungeon.floors.first.exercise.singular;
    final scene = dungeon.floors.first.scene;
    final text = Theme.of(context).textTheme;
    final enter = !open
        ? null
        : () => _push(
            // Quem já entrou não precisa rever a abertura.
            started
                ? DungeonPage(dungeon: dungeon)
                : DungeonOpeningPage(dungeon: dungeon),
          );

    return widget.frame.build(
      context,
      background: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 300),
        child: SizedBox.expand(
          key: ValueKey(scene),
          child: Image.asset(
            'assets/game/scenes/$scene',
            fit: BoxFit.cover,
            opacity: const AlwaysStoppedAnimation(0.7),
          ),
        ),
      ),
      stage: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (drag) {
          final speed = drag.primaryVelocity ?? 0;
          if (speed.abs() > 100) _show(index + (speed < 0 ? 1 : -1));
        },
        child: Stack(
          children: [
            Center(
              child: Semantics(
                button: true,
                enabled: open,
                label: 'Portal ${dungeon.name}',
                child: GestureDetector(
                  onTap: enter,
                  child: FittedBox(
                    child: PortalFrame(
                      scene: scene,
                      color: conquered ? AppColors.gold : AppColors.ice,
                      open: open,
                      seed: dungeon.rank.codeUnitAt(0),
                    ),
                  ),
                ),
              ),
            ),
            if (index > 0)
              Align(
                alignment: const Alignment(-1, 0.75),
                child: _Arrow(
                  Icons.chevron_left,
                  'Portal anterior',
                  () => _show(index - 1),
                ),
              ),
            if (index < Dungeon.all.length - 1)
              Align(
                alignment: const Alignment(1, 0.75),
                child: _Arrow(
                  Icons.chevron_right,
                  'Próximo portal',
                  () => _show(index + 1),
                ),
              ),
          ],
        ),
      ),
      bottom: [
        PlayTitle(
          above: 'PORTAL ${index + 1} DE ${Dungeon.all.length}',
          title: dungeon.name.toUpperCase(),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          border: AppColors.line,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      conquered
                          ? 'Torre conquistada'
                          : 'Andar ${progress.cleared + 1} de $floors',
                      style: text.labelLarge?.copyWith(
                        fontSize: 14,
                        color: conquered ? AppColors.gold : null,
                      ),
                    ),
                  ),
                  Text(
                    '${exercise[0].toUpperCase()}${exercise.substring(1)}',
                    style: text.bodyLarge?.copyWith(fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < floors; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: _Pip(
                          number: i + 1,
                          cleared: progress.isCleared(i),
                          current: open && i == progress.cleared,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PlayActions(
          left: GameTile(
            icon: const Icon(
              Icons.fitness_center,
              color: AppColors.fire,
              size: 30,
            ),
            label: 'Treino livre',
            onTap: () => _push(const PositionGuidePage()),
          ),
          main: GameButton(
            title: !open
                ? 'TRANCADO'
                : started && !conquered
                ? 'CONTINUAR'
                : 'ENTRAR',
            detail: !open
                ? null
                : conquered
                ? 'De novo'
                : 'Andar ${progress.cleared + 1}',
            onTap: enter,
          ),
          right: GameTile(
            icon: const Icon(Icons.checklist, color: AppColors.ice, size: 30),
            label: 'Portais',
            onTap: () => _push(const PortalsPage()),
          ),
        ),
        const SizedBox(height: 10),
        PlayCaption(
          !open
              ? 'Conquiste a ${required.name} para abrir'
              : conquered
              ? 'Você já pode voltar quando quiser'
              : index == Dungeon.all.length - 1
              ? 'Vença os $floors andares para concluir a torre'
              : 'Vença os $floors andares para abrir o próximo portal',
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: label,
    icon: Icon(icon, size: 40, color: AppColors.text),
  );
}

/// Um andar: vencido, atual ou trancado.
class _Pip extends StatelessWidget {
  const _Pip({
    required this.number,
    required this.cleared,
    required this.current,
  });

  final int number;
  final bool cleared;
  final bool current;

  @override
  Widget build(BuildContext context) => Container(
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: cleared
          ? AppColors.chosen
          : current
          ? AppColors.ice
          : AppColors.raised,
      borderRadius: BorderRadius.circular(8),
    ),
    child: current
        ? Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              fontSize: 20,
              color: AppColors.ink,
            ),
          )
        : Icon(
            cleared ? Icons.check : Icons.lock_outline,
            size: 17,
            color: cleared ? AppColors.text : AppColors.muted,
          ),
  );
}
