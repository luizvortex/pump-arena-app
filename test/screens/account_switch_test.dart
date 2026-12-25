import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_accounts.dart';
import '../fake_clans.dart';

class _NoReminders implements ReminderScheduler {
  @override
  Future<bool> allowed() async => true;

  @override
  Future<bool> allow() async => false;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Cada conta tem a sua torre, como no servidor.
class _Duels extends TrainingDuelGateway {
  _Duels(this.accounts, this.runes);
  final FakeAccounts accounts;
  final Map<String, int> runes;
  bool offline = false;
  @override
  bool get training => false;
  @override
  Future<DuelRecord> record() async {
    if (accounts.user == null) throw const DuelFailure(DuelError.signedOut);
    if (offline) throw const DuelFailure(DuelError.offline);
    final mine = runes[accounts.user!.id] ?? 0;
    return DuelRecord(
      modes: {Exercise.pushUp: Ranked(runes: mine, gold: mine)},
    );
  }
}

class _Clans extends FakeClans {
  _Clans(this.accounts) : super(inClan());
  final FakeAccounts accounts;
  @override
  Future<ClanHome> home() async {
    if (accounts.user == null) throw const ClanFailure(ClanError.signedOut);
    return super.home();
  }
}

/// A sessão só é conhecida quando a conta termina de iniciar.
class _SlowStart extends FakeAccounts {
  final _started = Completer<void>();
  void finish() {
    user = (id: 'ana', email: 'ana@b.co');
    _started.complete();
  }

  @override
  Future<void> start() => _started.future;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  void screen(WidgetTester tester, {bool still = true}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 891);
    addTearDown(tester.view.reset);
    if (!still) return;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openAccount(WidgetTester tester) async {
    await tap(tester, find.byIcon(Icons.menu));
    await tap(tester, find.text('Conta'));
  }

  Future<void> enter(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField), email);
    await tester.pump();
    await tester.tap(find.text('RECEBER CÓDIGO'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  Future<void> leave(WidgetTester tester) async {
    await tap(tester, find.text('Sair da conta'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('sair da conta na Campanha tira o ouro da torre', (t) async {
    screen(t);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final accounts = FakeAccounts()..user = (id: 'ana', email: 'ana@b.co');
    final duels = _Duels(accounts, {'ana': 450});
    await t.pumpWidget(
      PumpArenaApp(
        reminders: _NoReminders(),
        accounts: accounts,
        duels: duels,
        clans: _Clans(accounts),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('RANQUEADA'));
    await tap(t, find.text('Clã'));
    await tap(t, find.text('Jogar'));
    await tap(t, find.text('CAMPANHA'));
    final before = await ProgressStore().load();
    expect((before.towerGold, before.clanGold), (450, 125));
    await openAccount(t);
    await leave(t);
    await back(t);
    final after = await ProgressStore().load();
    expect((after.towerGold, after.clanGold), (0, 0));
  });

  testWidgets('a conta nova não vê as runas da anterior', (t) async {
    screen(t);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final accounts = FakeAccounts()..user = (id: 'ana', email: 'ana@b.co');
    final duels = _Duels(accounts, {'ana': 450});
    await t.pumpWidget(
      PumpArenaApp(reminders: _NoReminders(), accounts: accounts, duels: duels),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('RANQUEADA'));
    expect(find.text('450 runas'), findsOneWidget);
    await openAccount(t);
    await leave(t);
    await enter(t, 'bia@b.co');
    duels.offline = true;
    await back(t);
    expect(find.text('450 runas'), findsNothing);
  });

  testWidgets('ao entrar em celular novo, o ouro da conta aparece', (t) async {
    screen(t);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final accounts = FakeAccounts();
    await t.pumpWidget(
      PumpArenaApp(
        reminders: _NoReminders(),
        accounts: accounts,
        duels: _Duels(accounts, {'ana@b.co': 450}),
        clans: _Clans(accounts),
      ),
    );
    await t.pumpAndSettle();
    await openAccount(t);
    await enter(t, 'ana@b.co');
    await back(t);
    await tap(t, find.text('Mercado'));
    final p = await ProgressStore().load();
    expect((p.towerGold, p.clanGold), (450, 125));
  });

  testWidgets('reabrir sem internet na mesma conta mantém o ouro', (t) async {
    screen(t);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await ProgressStore().setTowerGold(450);
    await ProgressStore().setClanGold(125);
    final accounts = _SlowStart()..error = AccountError.offline;
    await t.pumpWidget(
      PumpArenaApp(
        reminders: _NoReminders(),
        accounts: accounts,
        duels: _Duels(accounts, {'ana': 450})..offline = true,
        clans: _Clans(accounts)..error = ClanError.offline,
      ),
    );
    await t.pumpAndSettle();
    // Ranqueada e clã abertos antes de a conta terminar de iniciar.
    // O indicador de espera não para: não dá para esperar assentar.
    for (final name in ['RANQUEADA', 'Clã']) {
      await t.tap(find.text(name));
      await t.pump(const Duration(milliseconds: 300));
    }
    accounts.finish();
    await t.pumpAndSettle();
    final p = await ProgressStore().load();
    expect((p.towerGold, p.clanGold), (450, 125));
  });

  testWidgets('reabrir sem sessão tira o ouro guardado', (t) async {
    screen(t);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await ProgressStore().setTowerGold(450);
    await ProgressStore().setClanGold(125);
    final accounts = FakeAccounts();
    await t.pumpWidget(
      PumpArenaApp(
        reminders: _NoReminders(),
        accounts: accounts,
        duels: _Duels(accounts, const {}),
        clans: _Clans(accounts),
      ),
    );
    await t.pumpAndSettle();
    final p = await ProgressStore().load();
    expect((p.towerGold, p.clanGold), (0, 0));
  });
}
