import 'dart:async';

import 'package:flutter/material.dart';

import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../food/domain/food_camera.dart';
import '../../../food/presentation/pages/food_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/pages/profile_page.dart';
import '../../../items/presentation/pages/items_page.dart';
import '../../../missions/domain/day_log.dart';
import '../../../missions/presentation/pages/missions_page.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/change_dialog.dart';
import '../widgets/main_menu.dart';
import 'start_page.dart';

/// Casca do app, com as abas principais.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.hunter,
    required this.onReplayIntro,
    required this.openFoodCamera,
  });

  final Hunter hunter;
  final VoidCallback onReplayIntro;
  final FoodCamera Function() openFoodCamera;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = ProgressStore();
  MainTab _tab = MainTab.start;
  Progress _progress = const Progress();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    // O dia pode ter virado com o app em segundo plano.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
    unawaited(_load());
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _log(DayLog Function(DayLog day) update) async {
    final change = await _store.log(DateTime.now(), update);
    if (!mounted) return;
    if (change.levels > 0 || change.milestones.isNotEmpty) {
      await showChange(context, change);
    }
  }

  Future<void> _load() async {
    final progress = await _store.load();
    if (mounted) setState(() => _progress = progress);
  }

  void _openFood() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodPage(
          hunter: widget.hunter,
          initial: _progress,
          openCamera: widget.openFoodCamera,
          onLog: (update) => unawaited(_log(update)),
          onRoutine: (routine) => unawaited(_store.saveRoutine(routine)),
        ),
      ),
    ),
  );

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
        MainTab.missions => MissionsPage(
          hunter: widget.hunter,
          progress: _progress,
          onLog: (update) => unawaited(_log(update)),
          onRoutine: (routine) => unawaited(_store.saveRoutine(routine)),
          onTrain: () => _open(MainTab.portals),
          onFood: _openFood,
        ),
        MainTab.portals => const PortalsPage(),
        MainTab.items => ItemsPage(hunter: widget.hunter, gold: _progress.gold),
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
