import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../hunter/data/hunter_store.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../pose/domain/muscle.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../../../pose/presentation/widgets/muscle_card.dart';
import '../../data/dungeon_progress_store.dart';
import '../../domain/dungeon.dart';
import '../../domain/dungeon_progress.dart';
import '../widgets/floor_plate.dart';

/// O portal por dentro: uma torre que se sobe andar por andar.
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
  Hunter? _hunter;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final progress = await _store.load(widget.dungeon);
    Hunter? hunter;
    try {
      if (!widget.demo) hunter = await HunterStore().load();
    } on Object catch (error) {
      debugPrint('Registro do Caçador não lido: $error');
    }
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _hunter = hunter;
    });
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
    final progress = _progress;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: progress == null
          ? null
          : SingleChildScrollView(
              child: Stack(
                children: [
                  const _TowerArt(),
                  SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            20,
                            _TowerArt.height - 70,
                            20,
                            24,
                          ),
                          child: _content(context, progress),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _content(BuildContext context, DungeonProgress progress) {
    final text = Theme.of(context).textTheme;
    final dungeon = widget.dungeon;
    final count = dungeon.floors.length;
    final conquered = progress.cleared >= count;
    final current = conquered ? count - 1 : progress.cleared;
    // O exercício da dungeon, já dito no portal: os andares não contam mais.
    final exercise = dungeon.floors.first.exercise;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          conquered
              ? 'RANK ${dungeon.rank}  ·  CONQUISTADA'
              : 'RANK ${dungeon.rank}',
          style: text.labelLarge?.copyWith(
            fontSize: 13,
            letterSpacing: 2,
            color: conquered ? AppColors.gold : AppColors.ice,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          dungeon.name.toUpperCase(),
          style: text.displayLarge?.copyWith(fontSize: 38),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 8,
          children: [
            _Fact(
              Icons.fitness_center,
              '${exercise.singular[0].toUpperCase()}'
              '${exercise.singular.substring(1)}',
            ),
            _Fact(
              Icons.schedule,
              'Cerca de ${_minutes(dungeon.floors[current])} min',
            ),
            _Fact(
              Icons.stairs_outlined,
              '${progress.cleared} de $count andares',
            ),
          ],
        ),
        const SizedBox(height: 18),
        ElevatedButton(
          onPressed: () => _enter(current, progress),
          child: Text(
            progress.defeatedIn(current) > 0
                ? 'CONTINUAR NO ANDAR ${current + 1}'
                : 'ENTRAR NO ANDAR ${current + 1}',
          ),
        ),
        const SizedBox(height: 22),
        // O andar 1 é a base.
        for (var i = count - 1; i >= 0; i--)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: FloorPlate(
              number: i + 1,
              count: count,
              scene: dungeon.floors.first.scene,
              status: progress.isCleared(i)
                  ? FloorStatus.cleared
                  : progress.isUnlocked(i)
                  ? FloorStatus.open
                  : FloorStatus.locked,
              progress: progress.isCleared(i)
                  ? 1
                  : progress.defeatedIn(i) / dungeon.floors[i].enemies.length,
              current: !conquered && i == current,
              avatar: _hunter?.avatar,
              onTap: progress.isUnlocked(i) ? () => _enter(i, progress) : null,
            ),
          ),
        const SectionTitle('Músculos trabalhados'),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, muscle) in Muscle.of(exercise).indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: MuscleCard(muscle)),
            ],
          ],
        ),
      ],
    );
  }

  /// Estimativa: golpes comuns, uns 3 segundos cada, mais as apresentações.
  static int _minutes(DungeonFloor floor) {
    var seconds = 0.0;
    for (final enemy in floor.enemies) {
      seconds += 5 + 3 * enemy.hp / (enemy.exercises.first.damage * 1.3);
    }
    return max(1, (seconds / 60).round());
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 19, color: AppColors.gold),
      const SizedBox(width: 7),
      Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15),
      ),
    ],
  );
}

/// A torre da história, que some no fundo.
class _TowerArt extends StatelessWidget {
  const _TowerArt();

  static const height = 340.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/game/story/4-torre.webp',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.9),
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.45, 0.8, 1],
              colors: [Color(0x0007090F), Color(0xCC07090F), AppColors.ink],
            ),
          ),
        ),
      ],
    ),
  );
}
