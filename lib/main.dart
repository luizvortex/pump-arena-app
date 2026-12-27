import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme/app_theme.dart';
import 'features/account/data/supabase_gateway.dart';
import 'features/account/domain/account.dart';
import 'features/account/domain/account_gateway.dart';
import 'features/account/presentation/pages/account_page.dart';
import 'features/clan/data/supabase_clan_gateway.dart';
import 'features/clan/domain/clan_gateway.dart';
import 'features/duel/data/supabase_duel_gateway.dart';
import 'features/duel/domain/duel_gateway.dart';
import 'features/dungeon/data/dungeon_progress_store.dart';
import 'features/dungeon/domain/dungeon.dart';
import 'features/dungeon/presentation/pages/dungeon_opening_page.dart';
import 'features/face/data/device_face_camera.dart';
import 'features/face/domain/face_camera.dart';
import 'features/food/data/device_food_camera.dart';
import 'features/food/domain/food_camera.dart';
import 'features/friends/data/server_invite_alerts.dart';
import 'features/friends/data/supabase_friend_gateway.dart';
import 'features/friends/domain/friend_gateway.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/hunter/data/hunter_store.dart';
import 'features/hunter/domain/hunter.dart';
import 'features/onboarding/presentation/pages/onboarding_page.dart';
import 'features/opening/app_opening_page.dart';
import 'features/progress/data/progress_store.dart';
import 'features/reminders/data/device_reminders.dart';
import 'features/reminders/domain/reminder_scheduler.dart';

void main() {
  // As fontes vão dentro do app: ele precisa funcionar sem internet.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'AIY food_V1 (Google)',
    ], await rootBundle.loadString('assets/food/LICENSE.txt'));
  });
  final alerts = ServerInviteAlerts.fromEnvironment();
  final accounts = SupabaseGateway.fromEnvironment(leaving: alerts?.leave);
  runApp(
    PumpArenaApp(
      opening: true,
      accounts: accounts,
      // Duelos e clãs usam o mesmo servidor e a mesma sessão da conta.
      duels: accounts == null ? null : SupabaseDuelGateway(),
      clans: accounts == null ? null : SupabaseClanGateway(),
      friends: accounts == null ? null : SupabaseFriendGateway(alerts: alerts),
    ),
  );
}

class PumpArenaApp extends StatefulWidget {
  const PumpArenaApp({
    super.key,
    this.opening = false,
    this.openFaceCamera = DeviceFaceCamera.new,
    this.openFoodCamera = DeviceFoodCamera.new,
    this.reminders,
    this.random,
    this.accounts,
    this.duels,
    this.clans,
    this.friends,
    this.now = DateTime.now,
  });

  /// Mostra a abertura antes da primeira tela.
  final bool opening;
  final FaceCamera Function() openFaceCamera;
  final FoodCamera Function() openFoodCamera;

  /// Nulo para usar os avisos do aparelho.
  final ReminderScheduler? reminders;
  final Random? random;

  /// Servidor das contas; nulo para jogar só no aparelho.
  final AccountGateway? accounts;

  /// Servidor dos duelos; nulo para só treinar com rival simulado.
  final DuelGateway? duels;

  /// Servidor dos clãs; nulo enquanto o app não tem servidor.
  final ClanGateway? clans;

  /// Servidor de amigos e salas; nulo enquanto o app não tem servidor.
  final FriendGateway? friends;

  /// Que horas são; os testes trocam.
  final DateTime Function() now;

  @override
  State<PumpArenaApp> createState() => _PumpArenaAppState();
}

class _PumpArenaAppState extends State<PumpArenaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _store = HunterStore();
  late final _reminders = widget.reminders ?? DeviceReminders();

  late final Account? _account = switch (widget.accounts) {
    final gateway? => Account(gateway, onRestored: _restored),
    null => null,
  };
  late final _changes = Listenable.merge([
    ProgressStore.saves,
    DungeonProgressStore.saves,
  ]);
  AppLifecycleListener? _lifecycle;

  late bool _opening = widget.opening;
  bool _loading = true;
  bool _replaying = false;
  Hunter? _hunter;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    if (_account case final account?) {
      _changes.addListener(account.changed);
      _lifecycle = AppLifecycleListener(
        onHide: account.flush,
        onResume: () => unawaited(account.sync()),
      );
      unawaited(account.start());
    }
  }

  @override
  void dispose() {
    if (_account case final account?) {
      _changes.removeListener(account.changed);
      _lifecycle?.dispose();
      account.dispose();
    }
    super.dispose();
  }

  /// O progresso da conta chegou neste aparelho.
  Future<void> _restored({required bool complete}) async {
    final firstTime = _hunter == null;
    await _load();
    if (!mounted) return;
    setState(() => _replaying = false);
    if (firstTime) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
    ProgressStore.saves.value++;
    DungeonProgressStore.saves.value++;
    if (complete) return;
    final context = _navigator.currentContext;
    if (context == null || !context.mounted) return;
    final review = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Falta o seu corpo'),
        content: const Text(
          'Peso, altura, idade e objetivo não estavam na conta. Reveja o '
          'registro para o app não usar números de exemplo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Depois'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Rever agora'),
          ),
        ],
      ),
    );
    if (review != true || !mounted) return;
    _navigator.currentState?.popUntil((route) => route.isFirst);
    setState(() => _replaying = true);
  }

  void _openAccount() => unawaited(
    _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => AccountPage(_account!)),
    ),
  );

  /// Sem internet a história segue: a aba Clã oferece a entrada de novo.
  Future<void> _enterAsGuest() async {
    try {
      await _account!.enterAsGuest();
    } on AccountFailure catch (failure) {
      final context = _navigator.currentContext;
      if (context != null && context.mounted) {
        showMessage(context, failure.error.message);
      }
    }
  }

  Future<void> _load() async {
    Hunter? hunter;
    try {
      hunter = await _store.load();
    } on Object catch (error) {
      // Sem conseguir ler, segue como primeira vez em vez de travar.
      debugPrint('Registro do Caçador não lido: $error');
    }
    if (!mounted) return;
    setState(() {
      _hunter = hunter;
      _loading = false;
    });
  }

  Future<void> _save(Hunter hunter) async {
    await _store.save(hunter);
    _account?.changed();
    // As metas do dia saem do registro.
    await ProgressStore().checkDay(widget.now());
  }

  /// Desiste de refazer o registro. A classe pode ter sido trocada antes.
  void _cancelReplay() {
    setState(() => _replaying = false);
    unawaited(_load());
  }

  void _register(Hunter hunter, {required bool enterPortal}) {
    unawaited(_save(hunter));
    setState(() {
      _hunter = hunter;
      _replaying = false;
    });
    if (!enterPortal) return;
    _navigator.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const DungeonOpeningPage(dungeon: Dungeon.cavernaDosGoblins),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigator,
    title: 'Pump Arena',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    // O app só fala português, seja qual for o idioma do celular.
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _opening
          ? AppOpeningPage(onDone: () => setState(() => _opening = false))
          : KeyedSubtree(key: const ValueKey('app'), child: _firstPage),
    ),
  );

  Widget get _firstPage => switch (_hunter) {
    _ when _loading => const Scaffold(backgroundColor: AppColors.ink),
    final hunter? when !_replaying => HomePage(
      hunter: hunter,
      onReplayIntro: () => setState(() => _replaying = true),
      openFoodCamera: widget.openFoodCamera,
      reminders: _reminders,
      account: _account,
      duels: widget.duels,
      clans: widget.clans,
      friends: widget.friends,
      now: widget.now,
    ),
    final hunter => OnboardingPage(
      initial: hunter,
      onDone: _register,
      openFaceCamera: widget.openFaceCamera,
      random: widget.random,
      // Quem está refazendo o registro já entra pela aba Caçador.
      onCancel: hunter == null ? null : _cancelReplay,
      onSignIn: _account == null || hunter != null ? null : _openAccount,
      onGuest: hunter == null && (_account?.guests ?? false)
          ? () => unawaited(_enterAsGuest())
          : null,
    ),
  };
}
