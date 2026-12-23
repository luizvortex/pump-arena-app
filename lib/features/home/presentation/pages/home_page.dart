import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/presentation/pages/dungeon_opening_page.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // A arte some no fundo escuro para o título entrar por cima.
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.7, 1],
                    colors: [Colors.white, Colors.transparent],
                  ).createShader(bounds),
                  child: Image.asset(
                    'assets/game/scenes/cavaleiro-flexao.webp',
                    width: double.infinity,
                    height: constraints.maxHeight * 0.5,
                    fit: BoxFit.cover,
                    alignment: Alignment.topLeft,
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Column(
                      children: [
                        Text(
                          'PUMP ARENA',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontSize: 44,
                            shadows: [
                              Shadow(
                                color: theme.colorScheme.primary,
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Transforme suor em dano',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Cada flexão é um golpe. Quanto mais fundo, mais forte.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 28),
                        ElevatedButton(
                          onPressed: () => _open(
                            context,
                            const DungeonOpeningPage(
                              dungeon: Dungeon.cavernaDosGoblins,
                            ),
                          ),
                          child: const Text('ENTRAR NA CAVERNA'),
                        ),
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: () =>
                              _open(context, const PositionGuidePage()),
                          child: const Text(
                            'Treino livre',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        if (kDebugMode && !kIsWeb)
                          TextButton(
                            onPressed: () => _open(
                              context,
                              const DungeonOpeningPage(
                                dungeon: Dungeon.cavernaDosGoblins,
                                demo: true,
                              ),
                            ),
                            child: Text(
                              'Ver demonstração sem câmera',
                              style: TextStyle(
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                          ),
                      ],
                    ),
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
