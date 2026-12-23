import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../../hunter/presentation/widgets/class_emblem.dart';
import '../../../hunter/presentation/widgets/hunter_card.dart';
import '../../../hunter/presentation/widgets/plan_charts.dart';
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
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.ice,
      unselectedItemColor: AppColors.muted,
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
    final text = Theme.of(context).textTheme;
    final hunterClass = hunter.hunterClass;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const LogoMark(size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          'PUMP ARENA',
                          style: text.displayLarge?.copyWith(fontSize: 24),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      AvatarView(
                        avatar: hunter.avatar,
                        size: (constraints.maxHeight * 0.36).clamp(150, 300),
                        accent: hunterClass.color,
                        radius: 28,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClassEmblem(hunterClass: hunterClass, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            hunterClass.label,
                            style: text.labelLarge?.copyWith(
                              color: hunterClass.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pronto para lutar, ${hunter.name}?',
                        textAlign: TextAlign.center,
                        style: text.displayLarge?.copyWith(fontSize: 38),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A torre continua de pé. Falta você.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge,
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    ElevatedButton(
                      onPressed: onChoosePortal,
                      child: const Text('ESCOLHER PORTAL'),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () =>
                          _open(context, const PositionGuidePage()),
                      child: const Text('Treino livre'),
                    ),
                    if (kDebugMode && !kIsWeb)
                      TextButton(
                        onPressed: () =>
                            _open(context, const PortalsPage(demo: true)),
                        child: const Text(
                          'Ver demonstração sem câmera',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                  ],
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
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              HunterCard(hunter: hunter),
              const SizedBox(height: 32),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Seu caminho',
                  style: Theme.of(
                    context,
                  ).textTheme.displayLarge?.copyWith(fontSize: 32),
                ),
              ),
              const SizedBox(height: 14),
              PlanCharts(hunter: hunter),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: onReplayIntro,
                child: const Text('Refazer registro'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
