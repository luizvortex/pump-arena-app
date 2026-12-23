import 'dart:async';

import 'package:flutter/material.dart';

import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/pages/profile_page.dart';
import '../../../items/presentation/pages/items_page.dart';
import '../../../missions/presentation/pages/missions_page.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/progress.dart';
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
  final _store = ProgressStore();
  MainTab _tab = MainTab.start;
  Progress _progress = const Progress();

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    unawaited(_load());
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final progress = await _store.load();
    if (mounted) setState(() => _progress = progress);
  }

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
        MainTab.start => StartPage(
          hunter: widget.hunter,
          progress: _progress,
          onOpen: _open,
        ),
        MainTab.missions => MissionsPage(hunter: widget.hunter),
        MainTab.portals => const PortalsPage(),
        MainTab.items => ItemsPage(hunter: widget.hunter),
        MainTab.profile => ProfilePage(
          hunter: widget.hunter,
          progress: _progress,
          onSpend: (choice) => unawaited(_store.spend(choice)),
          onReplayIntro: widget.onReplayIntro,
        ),
      },
      bottomNavigationBar: MainMenu(
        selected: _tab,
        onChanged: _open,
        // Há pontos esperando para serem distribuídos.
        notice: _progress.points > 0 ? MainTab.profile : null,
      ),
    ),
  );
}
