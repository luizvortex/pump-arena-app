import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/knight_art.dart';
import '../../../../core/widgets/system_window.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/hunter_license.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';

/// Casca do app, com as abas principais.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.hunter,
    required this.onReplayIntro,
  });

  final Hunter hunter;
  final VoidCallback onReplayIntro;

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
      0 => _StartView(
        hunter: widget.hunter,
        onChoosePortal: () => setState(() => _tab = 1),
      ),
      1 => const PortalsPage(),
      _ => _ProfileView(
        hunter: widget.hunter,
        onReplayIntro: widget.onReplayIntro,
      ),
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
  const _StartView({required this.hunter, required this.onChoosePortal});

  final Hunter hunter;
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
                KnightArt(height: constraints.maxHeight * 0.5),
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
                          'Pronto para lutar, ${hunter.name}?',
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

class _ProfileView extends StatelessWidget {
  const _ProfileView({required this.hunter, required this.onReplayIntro});

  final Hunter hunter;
  final VoidCallback onReplayIntro;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              SystemWindow(
                title: 'LICENÇA DE CAÇADOR',
                child: HunterLicense(hunter: hunter),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: onReplayIntro,
                child: const Text(
                  'Refazer registro',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
