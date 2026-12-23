import 'package:flutter/material.dart';

import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/pages/profile_page.dart';
import '../../../items/presentation/pages/items_page.dart';
import '../../../missions/presentation/pages/missions_page.dart';
import '../widgets/main_menu.dart';
import 'start_page.dart';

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
  MainTab _tab = MainTab.start;

  void _open(MainTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => PopScope(
    // Voltar leva primeiro ao Início.
    canPop: _tab == MainTab.start,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _open(MainTab.start);
    },
    child: Scaffold(
      extendBody: true,
      body: switch (_tab) {
        MainTab.start => StartPage(hunter: widget.hunter, onOpen: _open),
        MainTab.missions => MissionsPage(hunter: widget.hunter),
        MainTab.portals => const PortalsPage(),
        MainTab.items => ItemsPage(hunter: widget.hunter),
        MainTab.profile => ProfilePage(
          hunter: widget.hunter,
          onReplayIntro: widget.onReplayIntro,
        ),
      },
      bottomNavigationBar: MainMenu(selected: _tab, onChanged: _open),
    ),
  );
}
