import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../data/camera_pose_source.dart';
import '../../data/simulated_pose_source.dart';
import '../widgets/skeleton_painter.dart';
import 'workout_page.dart';

/// Ensina a posicionar o celular antes de abrir a câmera.
class PositionGuidePage extends StatelessWidget {
  const PositionGuidePage({
    super.key,
    this.dungeon,
    this.floorIndex = 0,
    this.startAt = 0,
    this.onDefeated,
    this.demo = false,
  });

  /// Nulo no treino livre.
  final Dungeon? dungeon;
  final int floorIndex;

  /// Inimigos do andar já derrotados antes.
  final int startAt;
  final ValueChanged<int>? onDefeated;
  final bool demo;

  void _start(BuildContext context) {
    // O ML Kit não existe na web, então lá só há a demonstração.
    final source = demo || kIsWeb ? SimulatedPoseSource() : CameraPoseSource();
    final dungeon = this.dungeon;
    final run = dungeon == null
        ? null
        : DungeonRun(dungeon, floorIndex: floorIndex, startAt: startAt);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            WorkoutPage(source: source, run: run, onDefeated: onDefeated),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Prepare o campo'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1.5,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/game/scenes/caverna-goblins.webp',
                            fit: BoxFit.cover,
                          ),
                          CustomPaint(
                            painter: SkeletonPainter(
                              frame: pushUpFrame(depth: 0, aspectRatio: 1.5),
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _Tip(
                    icon: Icons.stay_current_portrait,
                    title: 'Celular no chão, apoiado',
                    text: 'Encoste em algo firme, com a tela virada para você.',
                  ),
                  const _Tip(
                    icon: Icons.straighten,
                    title: 'A uns 2 metros de distância',
                    text: 'Você precisa aparecer inteiro, da cabeça aos pés.',
                  ),
                  const _Tip(
                    icon: Icons.switch_account_outlined,
                    title: 'Fique de lado para a câmera',
                    text: 'É assim que ela enxerga o cotovelo dobrar.',
                  ),
                  const _Tip(
                    icon: Icons.light_mode_outlined,
                    title: 'Capriche na luz',
                    text: 'Ambiente escuro atrapalha a contagem.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: ElevatedButton(
                onPressed: () => _start(context),
                child: const Text('ESTOU PRONTO'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
