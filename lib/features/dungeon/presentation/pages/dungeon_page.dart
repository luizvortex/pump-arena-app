import 'package:flutter/material.dart';

import '../../../../core/utils/format.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../../domain/dungeon.dart';

/// Mostra o que espera o jogador antes de entrar.
class DungeonPage extends StatelessWidget {
  const DungeonPage({super.key, required this.dungeon, this.demo = false});

  final Dungeon dungeon;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/${dungeon.rooms.first.scene}',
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
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 48, 24, 0),
                    children: [
                      Text(
                        dungeon.name.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: 34,
                          height: 1.2,
                          shadows: [
                            Shadow(
                              color: theme.colorScheme.primary,
                              blurRadius: 24,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      for (final (i, room) in dungeon.rooms.indexed)
                        _RoomRow(
                          room: room,
                          number: i + 1,
                          last: i == dungeon.rooms.length - 1,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            PositionGuidePage(dungeon: dungeon, demo: demo),
                      ),
                    ),
                    child: const Text('ENTRAR'),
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

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.number,
    required this.last,
  });

  final Room room;
  final int number;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enemy = room.enemy;
    final accent = enemy.isBoss
        ? const Color(0xFFFF5A36)
        : const Color(0xFFC79A55);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 112,
            child: Column(
              children: [
                Container(
                  width: enemy.isBoss ? 112 : 92,
                  height: enemy.isBoss ? 112 : 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent, width: 3),
                    color: const Color(0xFF1A2224),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    // Aproxima no rosto.
                    child: Transform.scale(
                      scale: 1.7,
                      alignment: const Alignment(0.12, -0.92),
                      child: Image.asset(
                        'assets/game/enemies/${enemy.sprite}',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 3,
                      constraints: const BoxConstraints(minHeight: 32),
                      color: const Color(0x80C79A55),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: enemy.isBoss ? 16 : 14,
                bottom: last ? 0 : 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    enemy.isBoss ? 'CHEFE' : 'SALA $number',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: accent,
                      fontSize: 12,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    enemy.name,
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    enemy.isBoss
                        ? '${formatDecimal(enemy.hp)} de vida. '
                              'Recupera vida se você parar.'
                        : '${formatDecimal(enemy.hp)} de vida',
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
