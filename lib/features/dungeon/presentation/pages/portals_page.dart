import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/dungeon_progress_store.dart';
import '../../domain/dungeon.dart';
import '../../domain/dungeon_progress.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../widgets/daily_portal_card.dart';
import '../widgets/floating_portal.dart';
import 'dungeon_opening_page.dart';

/// Escolha da dungeon: cada portal mostra um pouco do que há do outro lado.
class PortalsPage extends StatefulWidget {
  const PortalsPage({super.key, this.demo = false});

  /// Na demonstração, todos os portais já estão abertos.
  final bool demo;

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

  bool _open(Dungeon dungeon, Map<Dungeon, DungeonProgress> progress) =>
      switch (dungeon.requires) {
        final required? =>
          widget.demo || progress[required]!.conquers(required),
        null => true,
      };

  String _status(Dungeon dungeon, Map<Dungeon, DungeonProgress> progress) =>
      !_open(dungeon, progress)
      ? 'Conquiste a ${dungeon.requires!.name} para abrir'
      : progress[dungeon]!.conquers(dungeon)
      ? 'Conquistada'
      : '${progress[dungeon]!.cleared} de ${dungeon.floors.length} andares';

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                          children: [
                            DailyPortalCard(demo: widget.demo),
                            const SizedBox(height: 8),
                            for (final (i, dungeon) in Dungeon.all.indexed)
                              _Portal(
                                place: PortalPlace.values[i],
                                rank: 'RANK ${dungeon.rank}',
                                name: dungeon.name,
                                exercise: dungeon.floors.first.exercise.title,
                                status: _status(dungeon, progress),
                                conquered: progress[dungeon]!.conquers(dungeon),
                                mirrored: i.isOdd,
                                open: _open(dungeon, progress),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => DungeonOpeningPage(
                                      dungeon: dungeon,
                                      demo: widget.demo,
                                    ),
                                  ),
                                ),
                              ),
                            // Já têm lugar na campanha, mas ainda não dá para entrar.
                            for (final place in PortalPlace.values)
                              if (place.soon case final name?)
                                _Portal(
                                  place: place,
                                  rank: 'PORTAL ${place.index + 1}',
                                  name: name,
                                  status: 'Em breve',
                                  mirrored: place.index.isOdd,
                                ),
                          ],
                        ),
                      ),
                      if (!widget.demo)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PositionGuidePage(),
                              ),
                            ),
                            child: const Text('Treino livre'),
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

class _Portal extends StatelessWidget {
  const _Portal({
    required this.place,
    required this.rank,
    required this.name,
    required this.status,
    required this.mirrored,
    this.exercise,
    this.conquered = false,
    this.open = false,
    this.onTap,
  });

  final PortalPlace place;
  final String rank;
  final String name;
  final String status;
  final bool mirrored;
  final String? exercise;
  final bool conquered;
  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.gold;
    final theme = Theme.of(context);
    final cyan = theme.colorScheme.secondary;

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
              SizedBox(width: 190, child: FloatingPortal(place, open: open)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: mirrored
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      rank,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 14,
                        letterSpacing: 3,
                        color: open ? cyan : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      name.toUpperCase(),
                      textAlign: mirrored ? TextAlign.right : TextAlign.left,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 21,
                        height: 1.25,
                        letterSpacing: 1,
                        color: open ? Colors.white : Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (exercise case final exercise?)
                      Text(
                        exercise,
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
