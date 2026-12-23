import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../dungeon/data/dungeon_progress_store.dart';
import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/domain/dungeon_progress.dart';
import '../../../dungeon/presentation/pages/dungeon_opening_page.dart';
import '../../../dungeon/presentation/pages/dungeon_page.dart';

/// Portal em que o Caçador está, com o progresso de verdade. Não mostra
/// inimigos: o que há nos andares é surpresa.
class CurrentPortal extends StatefulWidget {
  const CurrentPortal({super.key});

  @override
  State<CurrentPortal> createState() => _CurrentPortalState();
}

class _CurrentPortalState extends State<CurrentPortal> {
  final _store = DungeonProgressStore();
  Dungeon _dungeon = Dungeon.all.first;
  DungeonProgress _progress = const DungeonProgress();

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

  /// A primeira que falta conquistar; com todas conquistadas, a última.
  Future<void> _load() async {
    for (final dungeon in Dungeon.all) {
      final progress = await _store.load(dungeon);
      if (progress.cleared < dungeon.floors.length ||
          dungeon == Dungeon.all.last) {
        if (!mounted) return;
        setState(() {
          _dungeon = dungeon;
          _progress = progress;
        });
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final floors = _dungeon.floors.length;
    final conquered = _progress.cleared >= floors;
    final started =
        _progress.cleared > 0 || _progress.defeated.values.any((n) => n > 0);
    final exercise = _dungeon.floors.first.exercise.singular;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/game/scenes/${_dungeon.floors.first.scene}',
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.2),
              excludeFromSemantics: true,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x0007090F), Color(0xE607090F)],
                  stops: [0, 0.8],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 84, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'SEU PORTAL',
                  style: text.labelLarge?.copyWith(
                    fontSize: 13,
                    letterSpacing: 2,
                    color: AppColors.ice,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _dungeon.name.toUpperCase(),
                  style: text.displayLarge?.copyWith(fontSize: 32),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    conquered
                        ? 'Torre conquistada'
                        : 'Andar ${_progress.cleared + 1} de $floors',
                    '${exercise[0].toUpperCase()}${exercise.substring(1)}',
                  ].join(' · '),
                  style: text.bodyLarge?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      // Quem já entrou não precisa rever a abertura.
                      builder: (_) => started
                          ? DungeonPage(dungeon: _dungeon)
                          : DungeonOpeningPage(dungeon: _dungeon),
                    ),
                  ),
                  child: Text(
                    conquered
                        ? 'ENTRAR DE NOVO'
                        : started
                        ? 'CONTINUAR'
                        : 'ENTRAR NO PORTAL',
                    textAlign: TextAlign.center,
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
