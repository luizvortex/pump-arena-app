import 'package:flutter/material.dart';

import '../../domain/dungeon_run.dart';

/// Um losango por sala: vencida, atual ou por vir. O do chefe é maior.
class RoomPips extends StatelessWidget {
  const RoomPips({super.key, required this.run});

  final DungeonState run;

  @override
  Widget build(BuildContext context) {
    final rooms = run.dungeon.rooms;
    return Semantics(
      label: 'Sala ${run.roomIndex + 1} de ${rooms.length}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, room) in rooms.indexed)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: room.enemy.isBoss ? 13 : 9,
                  height: room.enemy.isBoss ? 13 : 9,
                  decoration: BoxDecoration(
                    color: i < run.roomIndex
                        ? const Color(0xFFFFD54A)
                        : i == run.roomIndex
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
