import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';

/// Casca do app, com as abas principais.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  TextStyle? get _labelStyle =>
      Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 12);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: switch (_tab) {
      0 => _StartView(onChoosePortal: () => setState(() => _tab = 1)),
      1 => const PortalsPage(),
      _ => const Center(child: Text('Perfil (em breve)')),
    },
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: _tab,
      onTap: (index) => setState(() => _tab = index),
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedItemColor: Theme.of(context).colorScheme.primary,
      unselectedItemColor: Colors.white70,
      selectedLabelStyle: _labelStyle,
      unselectedLabelStyle: _labelStyle,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
        BottomNavigationBarItem(icon: Icon(Icons.fort), label: 'Masmorras'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
      ],
    ),
  );
}

class _StartView extends StatelessWidget {
  const _StartView({required this.onChoosePortal});

  final VoidCallback onChoosePortal;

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
                          'Cada repetição é um golpe. Quanto maior o movimento, mais forte.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 28),
                        ElevatedButton(
                          onPressed: onChoosePortal,
                          child: const Text('ESCOLHER PORTAL'),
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
                            onPressed: () =>
                                _open(context, const PortalsPage(demo: true)),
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
