import 'dart:async';

import 'package:flutter/material.dart';

import '../../../pose/presentation/pages/position_guide_page.dart';
import '../../data/dungeon_progress_store.dart';
import '../../domain/dungeon.dart';
import '../../domain/dungeon_progress.dart';
import '../widgets/floor_plate.dart';

/// Mapa da dungeon: uma torre que se sobe andar por andar.
class DungeonPage extends StatefulWidget {
  const DungeonPage({super.key, required this.dungeon, this.demo = false});

  final Dungeon dungeon;
  final bool demo;

  @override
  State<DungeonPage> createState() => _DungeonPageState();
}

class _DungeonPageState extends State<DungeonPage> {
  late final _store = DungeonProgressStore(
    scope: widget.demo ? 'demonstracao' : 'progresso',
  );

  /// Nulo enquanto carrega.
  DungeonProgress? _progress;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final progress = await _store.load(widget.dungeon);
    if (mounted) setState(() => _progress = progress);
  }

  /// Chamado a cada inimigo derrotado, para sair sem perder nada.
  void _onDefeated(int floor, int count) {
    final progress = (_progress ?? const DungeonProgress()).advance(
      widget.dungeon,
      floor,
      count,
    );
    setState(() => _progress = progress);
    unawaited(_store.save(widget.dungeon, progress));
  }

  void _enter(int floor, DungeonProgress progress) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PositionGuidePage(
          dungeon: widget.dungeon,
          floorIndex: floor,
          startAt: progress.defeatedIn(floor),
          onDefeated: (count) => _onDefeated(floor, count),
          demo: widget.demo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dungeon = widget.dungeon;
    final progress = _progress;
    final conquered = (progress?.cleared ?? 0) >= dungeon.floors.length;
    final current = conquered ? dungeon.floors.length - 1 : progress?.cleared;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/${dungeon.floors.first.scene}',
            fit: BoxFit.cover,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x80121212), Color(0xE6121212)],
              ),
            ),
          ),
          if (progress != null && current != null)
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  Text(
                    dungeon.name.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 32,
                      height: 1.2,
                      shadows: [
                        Shadow(
                          color: theme.colorScheme.primary,
                          blurRadius: 24,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    // Começa embaixo, no andar 1.
                    child: Center(
                      child: SingleChildScrollView(
                        reverse: true,
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: _Tower(
                            dungeon: dungeon,
                            progress: progress,
                            onEnter: (floor) => _enter(floor, progress),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    child: ElevatedButton(
                      onPressed: () => _enter(current, progress),
                      child: Text(
                        progress.defeatedIn(current) > 0
                            ? 'CONTINUAR NO ANDAR ${current + 1}'
                            : 'ENTRAR NO ANDAR ${current + 1}',
                      ),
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

class _Tower extends StatelessWidget {
  const _Tower({
    required this.dungeon,
    required this.progress,
    required this.onEnter,
  });

  final Dungeon dungeon;
  final DungeonProgress progress;
  final ValueChanged<int> onEnter;

  @override
  Widget build(BuildContext context) {
    final count = dungeon.floors.length;
    // Recuo lateral total entre a base e o topo da torre.
    const slope = 0.2;

    return Column(
      children: [
        for (var i = count - 1; i >= 0; i--)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: FloorPlate(
              number: i + 1,
              status: progress.isCleared(i)
                  ? FloorStatus.cleared
                  : progress.isUnlocked(i)
                  ? FloorStatus.open
                  : FloorStatus.locked,
              progress:
                  progress.defeatedIn(i) / dungeon.floors[i].enemies.length,
              bottomInset: slope * i / count,
              topInset: slope * (i + 1) / count,
              onTap: progress.isUnlocked(i) ? () => onEnter(i) : null,
            ),
          ),
      ],
    );
  }
}
