import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../game/portal_game.dart';
import '../../domain/dungeon.dart';
import 'dungeon_page.dart';

/// Abertura: o portal se rasga, a câmera atravessa e a dungeon se revela.
/// Um toque pula.
class DungeonOpeningPage extends StatefulWidget {
  const DungeonOpeningPage({
    super.key,
    required this.dungeon,
    this.demo = false,
  });

  final Dungeon dungeon;
  final bool demo;

  @override
  State<DungeonOpeningPage> createState() => _DungeonOpeningPageState();
}

class _DungeonOpeningPageState extends State<DungeonOpeningPage> {
  late final _game = PortalGame(
    scene: widget.dungeon.floors.first.scene,
    title: widget.dungeon.name.toUpperCase(),
    reveal: widget.dungeon.reveal,
    subtitle: 'PORTAL RANK ${widget.dungeon.rank}',
    onDone: _finish,
  );
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quem pediu menos movimento no aparelho vai direto ao mapa.
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) =>
            DungeonPage(dungeon: widget.dungeon, demo: widget.demo),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Semantics(
      button: true,
      label: 'Pular abertura',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(game: _game),
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Text(
                    'Toque para pular',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 13,
                      color: Colors.white54,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
