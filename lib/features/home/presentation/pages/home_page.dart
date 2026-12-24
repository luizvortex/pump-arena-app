import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../account/domain/account.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../duel/presentation/duel_flow.dart';
import '../../../dungeon/presentation/pages/portals_page.dart';
import '../../../food/domain/food_camera.dart';
import '../../../food/presentation/pages/food_page.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/pages/hunter_page.dart';
import '../../../market/domain/market.dart';
import '../../../market/presentation/pages/market_page.dart';
import '../../../missions/domain/day_log.dart';
import '../../../missions/presentation/pages/missions_page.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/change_dialog.dart';
import '../../../rank/presentation/pages/rank_page.dart';
import '../../../reminders/domain/reminder_plan.dart';
import '../../../reminders/domain/reminder_scheduler.dart';
import '../widgets/main_menu.dart';
import 'start_page.dart';

/// Casca do app, com as abas principais.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.hunter,
    required this.onReplayIntro,
    required this.openFoodCamera,
    required this.reminders,
    this.account,
    this.duels,
  });

  final Hunter hunter;
  final VoidCallback onReplayIntro;
  final FoodCamera Function() openFoodCamera;
  final ReminderScheduler reminders;
  final Account? account;

  /// Servidor dos duelos; nulo para só treinar com rival simulado.
  final DuelGateway? duels;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = ProgressStore();
  MainTab _tab = MainTab.start;
  Progress _progress = const Progress();
  Market _market = Sample.market;
  late final AppLifecycleListener _lifecycle;

  /// O Início está à vista, sem outra tela ou aviso por cima.
  bool _onTop = false;

  /// Marcando algo ou mostrando um rank: um aviso de cada vez.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    // O dia pode ter virado com o app em segundo plano.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        setState(() {});
        _remind();
      },
    );
    unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onTop = ModalRoute.isCurrentOf(context) ?? true;
    // Ao voltar de um treino ou da alimentação.
    if (_onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showRank());
    }
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _log(DayLog Function(DayLog day) update) async {
    _busy = true;
    try {
      final change = await _store.log(DateTime.now(), update);
      if (!mounted) return;
      if (change.levels > 0 || change.milestones.isNotEmpty) {
        await showChange(context, change);
      }
    } finally {
      _busy = false;
    }
    await _load();
  }

  /// O Sistema revela o rank, ou mostra que ele subiu.
  Future<void> _showRank() async {
    final rank = _progress.newRank;
    if (rank == null || !mounted || !_onTop || _busy) return;
    _busy = true;
    final previous = _progress.seenRank;
    try {
      await _store.sawRank(rank);
      if (!mounted) return;
      await Navigator.of(context).push(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, _, _) => RankPage(rank: rank, previous: previous),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> _load() async {
    final progress = await _store.load();
    if (!mounted) return;
    setState(() => _progress = progress);
    _remind();
    unawaited(_showRank());
  }

  /// Refaz os avisos: o que já foi cumprido sai do plano.
  void _remind() => unawaited(
    widget.reminders.replace(
      planReminders(widget.hunter, _progress, DateTime.now()),
    ),
  );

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

  void _openDuel() => DuelFlow(
    hunter: widget.hunter,
    online: widget.duels,
    onSignIn: switch (widget.account) {
      final account? => () => unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AccountPage(account)),
        ),
      ),
      null => null,
    },
  ).open(context);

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
          onAllowReminders: widget.reminders.allow,
        ),
        MainTab.portals => PortalsPage(onDuel: _openDuel),
        MainTab.hunter => HunterPage(
          hunter: widget.hunter,
          progress: _progress,
          onSpend: (choice) => unawaited(_store.spend(choice)),
          onReplayIntro: widget.onReplayIntro,
          account: widget.account,
        ),
        MainTab.market => MarketPage(
          market: _market,
          onChanged: (market) => setState(() => _market = market),
        ),
      },
      bottomNavigationBar: MainMenu(
        selected: _tab,
        onChanged: _open,
        // Há pontos esperando para serem distribuídos.
        notice: _progress.points > 0 ? MainTab.hunter : null,
      ),
    ),
  );
}
