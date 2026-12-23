import 'package:flutter/material.dart';

import '../../domain/dungeon_run.dart';

/// Um losango por inimigo do andar: vencido, atual ou por vir.
class EnemyPips extends StatelessWidget {
  const EnemyPips({super.key, required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) {
    final enemies = run.floor.enemies;
    return Semantics(
      label: 'Inimigo ${run.enemyIndex + 1} de ${enemies.length}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, enemy) in enemies.indexed)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: enemy.isBoss ? 13 : 9,
                  height: enemy.isBoss ? 13 : 9,
                  decoration: BoxDecoration(
                    color: i < run.defeated
                        ? const Color(0xFFFFD54A)
                        : i == run.enemyIndex
                        ? const Color(0xFFFF5A36)
                        : const Color(0x99121212),
                    border: Border.all(
                      color: const Color(0xFFC79A55),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
