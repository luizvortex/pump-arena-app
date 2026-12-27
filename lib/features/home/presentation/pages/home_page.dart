import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/utils/day_watch.dart';
import '../../../account/domain/account.dart';
import '../../../account/domain/account_gateway.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../clan/domain/clan_day.dart';
import '../../../clan/domain/clan_gateway.dart';
import '../../../clan/domain/clan_hall.dart';
import '../../../clan/presentation/clan_page.dart';
import '../../../duel/domain/duel.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../duel/presentation/duel_flow.dart';
import '../../../food/domain/food_camera.dart';
import '../../../food/presentation/pages/food_page.dart';
import '../../../friends/domain/friend_gateway.dart';
import '../../../friends/domain/friend_hall.dart';
import '../../../friends/presentation/friends_flow.dart';
import '../../../friends/presentation/widgets/friend_parts.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/pages/hunter_page.dart';
import '../../../market/domain/market.dart';
import '../../../market/presentation/pages/market_page.dart';
import '../../../missions/domain/day_log.dart';
import '../../../missions/domain/mission.dart';
import '../../../missions/domain/routine.dart';
import '../../../missions/presentation/pages/missions_page.dart';
import '../../../pose/domain/exercise.dart';
import '../../../progress/data/progress_store.dart';
import '../../../ranked/domain/season.dart';
import '../../../ranked/presentation/pages/season_page.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/change_dialog.dart';
import '../../../rank/presentation/pages/rank_page.dart';
import '../../../reminders/domain/reminder_plan.dart';
import '../../../reminders/domain/reminder_scheduler.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../widgets/main_menu.dart';
import 'play_page.dart';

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
    this.clans,
    this.friends,
    this.now = DateTime.now,
  });

  final Hunter hunter;
  final VoidCallback onReplayIntro;
  final FoodCamera Function() openFoodCamera;
  final ReminderScheduler reminders;
  final Account? account;

  /// Servidor dos duelos; nulo para só treinar com rival simulado.
  final DuelGateway? duels;

  /// Servidor dos clãs; nulo enquanto o app não tem servidor.
  final ClanGateway? clans;

  /// Servidor de amigos e salas; nulo enquanto o app não tem servidor.
  final FriendGateway? friends;
  final DateTime Function() now;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = ProgressStore();
  MainTab _tab = MainTab.play;
  Progress _progress = const Progress();
  late Market _market = Sample.marketOn(widget.now());

  /// Jogar abre na campanha.
  bool _ranked = false;

  /// As torres como o servidor informou; nulas enquanto não chegam.
  DuelRecord? _towers;
  DuelError? _towerError;

  /// Só a resposta do último pedido vale.
  int _towerRequest = 0;

  /// De quem são as runas e o clã na tela; nulo antes de saber.
  ({String? user})? _owner;
  late Exercise _exercise = widget.hunter.hunterClass.specialty;
  late final DayWatch _day;

  late final ClanHall? _clan = switch (widget.clans) {
    final gateway? => ClanHall(
      gateway,
      onGold: (gold) => unawaited(_store.setClanGold(gold)),
      now: widget.now,
    ),
    null => null,
  };

  late final FriendHall? _friends = switch (widget.friends) {
    final gateway? => FriendHall(gateway),
    null => null,
  };

  /// Só com o app à vista a pessoa aparece como online.
  late final AppLifecycleListener _lifecycle;

  /// A casca está à vista, sem outra tela ou aviso por cima.
  bool _onTop = false;

  /// Marcando algo ou mostrando um rank: um aviso de cada vez.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    // O treino pode acabar de ser guardado depois da volta à casca.
    ProgressStore.saves.addListener(_strike);
    widget.account?.addListener(_followAccount);
    _day = DayWatch(now: widget.now, () {
      setState(() => _market = Sample.marketOn(widget.now(), _market));
      _remind();
    });
    _lifecycle = AppLifecycleListener(
      onHide: () => _friends?.sleep(),
      onShow: _wakeFriends,
    );
    _wakeFriends();
    unawaited(_load());
  }

  /// Sem conta não há o que perguntar ao servidor.
  void _wakeFriends() {
    final account = widget.account;
    if (account == null || (account.ready && account.user != null)) {
      _friends?.wake();
    } else {
      _friends?.sleep();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onTop = ModalRoute.isCurrentOf(context) ?? true;
    // Ao voltar de um treino ou da alimentação.
    if (_onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showRank());
      if (_followAccount()) return;
      // Um duelo pode ter mudado as runas.
      if (_ranked) unawaited(_loadTower());
      if (_tab == MainTab.clan) {
        unawaited(_openClan());
      } else {
        unawaited(_strike());
      }
    }
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    ProgressStore.saves.removeListener(_strike);
    widget.account?.removeListener(_followAccount);
    _day.dispose();
    _clan?.dispose();
    _friends?.dispose();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _log(DayLog Function(DayLog day) update) async {
    _busy = true;
    try {
      final change = await _store.log(widget.now(), update);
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

  /// Antes disso o servidor responderia "sem conta" a quem tem uma.
  bool get _accountReady => widget.account?.ready ?? true;

  /// Se a conta é outra, apaga o que era da anterior e lê o da nova.
  bool _followAccount() {
    final account = widget.account;
    if (account == null || !account.ready) return false;
    final owner = (user: account.user?.id);
    if (owner == _owner) return false;
    // Reabrir o app na mesma conta não é troca: o ouro guardado continua.
    if (_owner != null || owner.user == null) {
      _towerRequest++;
      setState(() {
        _towers = null;
        _towerError = null;
      });
      unawaited(_store.setTowerGold(0));
      _clan?.forget();
      _friends?.forget();
    }
    _owner = owner;
    _wakeFriends();
    unawaited(_loadTower());
    unawaited(_openClan());
    return true;
  }

  Future<void> _loadTower() async {
    final duels = widget.duels;
    if (duels == null || !_accountReady) return;
    final request = ++_towerRequest;
    DuelRecord? towers;
    DuelError? error;
    try {
      towers = await duels.record();
    } on DuelFailure catch (failure) {
      error = failure.error;
    } on Object catch (failure) {
      debugPrint('Torre ranqueada não lida: $failure');
      error = DuelError.unknown;
    }
    if (!mounted || request != _towerRequest) return;
    setState(() {
      // Sem internet, continua valendo o que já se sabia.
      if (towers != null || error == DuelError.signedOut) _towers = towers;
      _towerError = error;
    });
    if (towers != null || error == DuelError.signedOut) {
      await _store.setTowerGold(towers?.gold ?? 0);
    }
  }

  DuelCard get _card => DuelCard(
    name: widget.hunter.name,
    avatar: widget.hunter.avatar,
    hunterClass: widget.hunter.hunterClass,
  );

  Future<void> _openClan() async {
    if (_clan == null || !_accountReady) return;
    final reps = clanReps((await _store.load()).workouts, widget.now());
    if (mounted) await _clan.open(_card, reps);
  }

  /// De volta de um treino: os golpes vão para o clã, se houver um.
  Future<void> _strike() async {
    if (_clan == null || !_accountReady) return;
    final reps = clanReps((await _store.load()).workouts, widget.now());
    if (mounted) await _clan.strike(reps);
  }

  void _setMode({required bool ranked}) {
    setState(() => _ranked = ranked);
    if (ranked) unawaited(_loadTower());
  }

  /// Refaz os avisos: o que já foi cumprido sai do plano.
  void _remind() => unawaited(
    widget.reminders.replace(
      planReminders(widget.hunter, _progress, widget.now()),
    ),
  );

  void _changeRoutine(Routine Function(Routine routine) update) =>
      unawaited(_store.changeRoutine(widget.now(), update));

  Future<bool> _allowReminders() async {
    final allowed = await widget.reminders.allow();
    if (allowed && mounted) _remind();
    return allowed;
  }

  void _openFood() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodPage(
          hunter: widget.hunter,
          initial: _progress,
          openCamera: widget.openFoodCamera,
          onLog: (update) => unawaited(_log(update)),
          onRoutine: _changeRoutine,
          now: widget.now,
        ),
      ),
    ),
  );

  /// Nulo enquanto o app não tem servidor.
  VoidCallback? get _openAccount => switch (widget.account) {
    final account? => () => unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => AccountPage(account))),
    ),
    null => null,
  };

  /// Nulo fora das versões de teste.
  VoidCallback? get _enterAsGuest => switch (widget.account) {
    final account? when account.guests => () => unawaited(_guest(account)),
    _ => null,
  };

  Future<void> _guest(Account account) async {
    try {
      await account.enterAsGuest();
    } on AccountFailure catch (failure) {
      if (mounted) showMessage(context, failure.error.message);
    }
  }

  void _openSettings() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          account: widget.account,
          onRoutine: _changeRoutine,
          onRemindersAllowed: widget.reminders.allowed,
          onAllowReminders: _allowReminders,
          onReplayIntro: widget.onReplayIntro,
        ),
      ),
    ),
  );

  void _openSeason() {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SeasonPage(
            gateway: switch (widget.duels) {
              final SeasonGateway seasons => seasons,
              _ => null,
            },
            mode: _exercise,
            onSignIn: _openAccount,
          ),
        ),
      ),
    );
  }

  FriendsFlow get _friendsFlow => FriendsFlow(
    hall: _friends!,
    card: _card,
    onSignIn: _openAccount,
    onGuest: _enterAsGuest,
    now: widget.now,
  );

  void _openDuel() => DuelFlow(
    hunter: widget.hunter,
    online: widget.duels,
    onSignIn: _openAccount,
  ).open(context, exercise: _exercise);

  /// Pontos a distribuir e missões que faltam hoje.
  Map<MainTab, int> get _notices => {
    MainTab.hunter: _progress.points,
    MainTab.missions: Mission.daily(
      _progress,
      widget.hunter,
      widget.now(),
    ).where((m) => !m.complete).length,
  };

  void _open(MainTab tab) {
    setState(() => _tab = tab);
    if (tab == MainTab.clan) unawaited(_openClan());
    // Um fôlego doado no clã muda o da ranqueada.
    if (tab == MainTab.play && _ranked) unawaited(_loadTower());
  }

  /// O convite de um amigo aparece por cima de qualquer aba.
  Widget _withInvite(Widget tab) {
    final hall = _friends;
    if (hall == null) return tab;
    return Stack(
      fit: StackFit.expand,
      children: [
        tab,
        InviteWindow(
          hall: hall,
          onEnter: (invite) => unawaited(_friendsFlow.accept(context, invite)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Voltar leva primeiro a Jogar.
    canPop: _tab == MainTab.play,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _open(MainTab.play);
    },
    child: Scaffold(
      extendBody: true,
      body: _withInvite(switch (_tab) {
        MainTab.play => PlayPage(
          hunter: widget.hunter,
          progress: _progress,
          now: widget.now,
          rankedMode: _ranked,
          onMode: (ranked) => _setMode(ranked: ranked),
          towers: _towers,
          towerError: _towerError,
          online: widget.duels != null,
          onTowerRetry: () => unawaited(_loadTower()),
          onSeason: _openSeason,
          exercise: _exercise,
          onExercise: (exercise) => setState(() => _exercise = exercise),
          onDuel: _openDuel,
          onHunter: () => _open(MainTab.hunter),
          onMissions: () => _open(MainTab.missions),
          onSettings: _openSettings,
          onAccount: _openAccount,
          friends: _friends,
          onFriends: () => _friendsFlow.openList(context, exercise: _exercise),
        ),
        MainTab.clan => ClanPage(
          hall: _clan,
          card: _card,
          gold: _progress.gold,
          onSignIn: _openAccount,
          onGuest: _enterAsGuest,
          onRetry: () => unawaited(_openClan()),
          onTrain: () => setState(() {
            _ranked = false;
            _tab = MainTab.play;
          }),
        ),
        MainTab.missions => MissionsPage(
          hunter: widget.hunter,
          progress: _progress,
          onLog: (update) => unawaited(_log(update)),
          onRoutine: _changeRoutine,
          onTrain: () => setState(() {
            _ranked = false;
            _tab = MainTab.play;
          }),
          onFood: _openFood,
          onRemindersAllowed: widget.reminders.allowed,
          onAllowReminders: _allowReminders,
          now: widget.now,
        ),
        MainTab.hunter => HunterPage(
          hunter: widget.hunter,
          progress: _progress,
          onSpend: (choice) => unawaited(_store.spend(choice)),
          onReplayIntro: widget.onReplayIntro,
          account: widget.account,
        ),
        MainTab.market => MarketPage(
          market: _market,
          avatar: widget.hunter.avatar,
          onChanged: (market) => setState(() => _market = market),
        ),
      }),
      bottomNavigationBar: MainMenu(
        selected: _tab,
        onChanged: _open,
        notices: _notices,
      ),
    ),
  );
}
