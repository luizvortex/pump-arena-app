import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../duel/presentation/widgets/duel_entry_card.dart';
import '../../data/dungeon_progress_store.dart';
import '../../domain/dungeon.dart';
import '../../domain/dungeon_progress.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../widgets/daily_portal_card.dart';
import '../widgets/portal_frame.dart';
import 'dungeon_opening_page.dart';

/// Escolha da dungeon: cada portal mostra um pouco do que há do outro lado.
class PortalsPage extends StatefulWidget {
  const PortalsPage({super.key, this.demo = false, this.onDuel});

  /// Na demonstração, todos os portais já estão abertos.
  final bool demo;

  /// Abre o duelo; nulo na demonstração.
  final VoidCallback? onDuel;

  @override
  State<PortalsPage> createState() => _PortalsPageState();
}

class _PortalsPageState extends State<PortalsPage> {
  late final _store = DungeonProgressStore(
    scope: widget.demo ? 'demonstracao' : 'progresso',
  );

  /// Nulo enquanto carrega.
  Map<Dungeon, DungeonProgress>? _progress;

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

  static bool _conquered(Dungeon dungeon, DungeonProgress? progress) =>
      (progress?.cleared ?? 0) >= dungeon.floors.length;

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return Scaffold(
      backgroundColor: AppColors.ink,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          'PORTAIS',
          style: Theme.of(
            context,
          ).textTheme.displayLarge?.copyWith(fontSize: 32),
        ),
      ),
      body: progress == null
          ? null
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    children: [
                      if (widget.onDuel case final onDuel?) ...[
                        DuelEntryCard(onTap: onDuel),
                        const SizedBox(height: 12),
                      ],
                      DailyPortalCard(demo: widget.demo),
                      const SizedBox(height: 8),
                      for (final (i, dungeon) in Dungeon.all.indexed)
                        _Portal(
                          dungeon: dungeon,
                          progress: progress[dungeon]!,
                          mirrored: i.isOdd,
                          open: switch (dungeon.requires) {
                            final required? =>
                              widget.demo ||
                                  _conquered(required, progress[required]),
                            null => true,
                          },
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DungeonOpeningPage(
                                dungeon: dungeon,
                                demo: widget.demo,
                              ),
                            ),
                          ),
                        ),
                      if (!widget.demo) ...[
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PositionGuidePage(),
                            ),
                          ),
                          child: const Text('Treino livre'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _Portal extends StatelessWidget {
  const _Portal({
    required this.dungeon,
    required this.progress,
    required this.mirrored,
    required this.open,
    required this.onTap,
  });

  final Dungeon dungeon;
  final DungeonProgress progress;
  final bool mirrored;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.gold;
    final theme = Theme.of(context);
    final cyan = theme.colorScheme.secondary;
    final conquered = _PortalsPageState._conquered(dungeon, progress);
    final status = !open
        ? 'Conquiste a ${dungeon.requires!.name} para abrir'
        : conquered
        ? 'Conquistada'
        : '${progress.cleared} de ${dungeon.floors.length} andares';
    final exercise = dungeon.floors.first.exercise.singular;

    return Semantics(
      button: true,
      enabled: open,
      child: InkWell(
        onTap: open ? onTap : null,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            textDirection: mirrored ? TextDirection.rtl : TextDirection.ltr,
            children: [
              PortalFrame(
                scene: dungeon.floors.first.scene,
                color: conquered ? gold : cyan,
                open: open,
                seed: dungeon.rank.codeUnitAt(0),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: mirrored
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RANK ${dungeon.rank}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 14,
                        letterSpacing: 3,
                        color: open ? cyan : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dungeon.name.toUpperCase(),
                      textAlign: mirrored ? TextAlign.right : TextAlign.left,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 21,
                        height: 1.25,
                        letterSpacing: 1,
                        color: open ? Colors.white : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${exercise[0].toUpperCase()}${exercise.substring(1)}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 15,
                        color: open ? Colors.white : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      textAlign: mirrored ? TextAlign.right : TextAlign.left,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        color: open && conquered ? gold : Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
