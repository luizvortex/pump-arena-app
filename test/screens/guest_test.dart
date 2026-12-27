import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/features/settings/domain/legal_text.dart';
import 'package:pump_arena/features/settings/presentation/pages/legal_page.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_accounts.dart';
import '../fake_clans.dart';

const _outputDir = String.fromEnvironment('SCREENSHOTS');

class _Reminders implements ReminderScheduler {
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> allow() async => true;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Só responde a quem entrou, como o servidor.
class _Clans extends FakeClans {
  _Clans(this.accounts);
  final FakeAccounts accounts;

  @override
  Future<ClanHome> home() async {
    if (accounts.user == null) throw const ClanFailure(ClanError.signedOut);
    return super.home();
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  final button = find.text('Entrar sem conta');

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
  }

  Future<FakeAccounts> open(
    WidgetTester tester, {
    bool guests = true,
    bool registered = true,
    Size size = const Size(411, 891),
    double letter = 1,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    final platform = tester.platformDispatcher
      ..textScaleFactorTestValue = letter
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
    if (registered) await HunterStore().save(const Hunter(name: 'Ana'));
    final accounts = FakeAccounts()..guests = guests;
    await tester.pumpWidget(
      PumpArenaApp(
        reminders: _Reminders(),
        accounts: accounts,
        clans: _Clans(accounts),
      ),
    );
    await settle(tester);
    return accounts;
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target.first);
    await tester.pumpAndSettle();
    await tester.tap(target.first);
    await settle(tester);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_outputDir.isEmpty) return;
    debugDisableShadows = false;
    unawaited(tester.binding.reassembleApplication());
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(File('$_outputDir/$name.png').absolute.uri),
    );
    debugDisableShadows = true;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Account.delay);
  }

  testWidgets('na aba Clã, entra sem conta e já pode fundar um clã', (
    tester,
  ) async {
    final accounts = await open(tester);
    await tap(tester, find.text('Clã'));
    await shot(tester, 'cla-entrar-sem-conta');
    // O aceite fica à vista antes de criar a conta, e cada texto abre.
    await tap(tester, find.text('ENTRAR NA CONTA'));
    await shot(tester, 'conta-aceite');
    expect(find.textContaining('você aceita os termos'), findsOneWidget);
    for (final (link, title) in [
      ('Ler os termos', LegalText.terms.title),
      ('Ler a privacidade', LegalText.privacy.title),
    ]) {
      await tap(tester, find.text(link));
      expect(find.byType(LegalPage), findsOneWidget);
      expect(find.text(title.toUpperCase()), findsWidgets);
      await tester.binding.handlePopRoute();
      await settle(tester);
    }
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tap(tester, button);
    expect(accounts.user!.guest, isTrue);
    expect(find.text('JUNTE-SE A UM CLÃ'), findsOneWidget);
    await tap(tester, find.text('FUNDAR MEU CLÃ'));
    expect(find.text('JUNTE-SE A UM CLÃ'), findsNothing);
    await shot(tester, 'cla-fundar-como-visitante');
    await close(tester);
  });

  testWidgets('servidor sem a entrada ligada explica e deixa tentar', (
    tester,
  ) async {
    final accounts = await open(tester);
    accounts.error = AccountError.guests;
    await tap(tester, find.text('Clã'));
    await tap(tester, button);
    expect(find.text(AccountError.guests.message), findsOneWidget);
    expect(accounts.user, isNull);
    accounts.error = null;
    await tap(tester, button);
    expect(find.text('JUNTE-SE A UM CLÃ'), findsOneWidget);
    await close(tester);
  });

  testWidgets('na abertura, entra sem conta e a história começa', (
    tester,
  ) async {
    final accounts = await open(tester, registered: false);
    await shot(tester, 'abertura-entrar-sem-conta');
    await tap(tester, button);
    expect(accounts.user!.guest, isTrue);
    expect(find.text('COMEÇAR'), findsNothing);
    await close(tester);
  });

  testWidgets('na abertura sem internet, a história começa igual', (
    tester,
  ) async {
    final accounts = await open(tester, registered: false);
    accounts.error = AccountError.offline;
    await tap(tester, button);
    expect(accounts.user, isNull);
    expect(find.text('COMEÇAR'), findsNothing);
    expect(find.text(AccountError.offline.message), findsOneWidget);
    await close(tester);
  });

  testWidgets('na tela Conta, entra, volta e encerra a visita', (tester) async {
    final accounts = await open(tester);
    Future<void> account() async {
      await tap(tester, find.byIcon(Icons.menu));
      await tap(tester, find.text('Conta'));
    }

    await account();
    await shot(tester, 'conta-entrar-sem-conta');
    await tap(tester, button);
    expect(accounts.user!.guest, isTrue);
    expect(button, findsNothing);

    await account();
    expect(find.text('VISITANTE'), findsOneWidget);
    expect(find.text('Sair da conta'), findsNothing);
    expect(find.text('Apagar conta'), findsNothing);
    await shot(tester, 'conta-visitante');
    await tap(tester, find.text('Encerrar visita'));
    await tap(tester, find.text('Cancelar'));
    expect(accounts.user, isNotNull);
    await tap(tester, find.text('Encerrar visita'));
    await tap(tester, find.text('Encerrar'));
    expect(accounts.user, isNull);
    expect(accounts.saved, isNull);
    expect((await HunterStore().load())!.name, 'Ana');
    await close(tester);
  });

  testWidgets('nas Configurações, o visitante não vê promessa de e-mail', (
    tester,
  ) async {
    final accounts = await open(tester);
    await accounts.enterAsGuest();
    await tap(tester, find.byIcon(Icons.menu));
    await tap(tester, find.text('Configurações'));
    expect(find.text('Visitante'), findsOneWidget);
    expect(find.textContaining('guarda seu e-mail'), findsNothing);
    expect(find.textContaining('sem e-mail'), findsOneWidget);
    await tap(tester, find.text('Encerrar visita'));
    expect(find.text('Encerrar a visita?'), findsOneWidget);
    await close(tester);
  });

  testWidgets('fora da versão de teste o botão não aparece', (tester) async {
    await open(tester, guests: false);
    await tap(tester, find.text('Clã'));
    expect(find.text('ENTRAR NA CONTA'), findsOneWidget);
    expect(button, findsNothing);
    await close(tester);
  });

  for (final size in const [Size(320, 568), Size(640, 360)]) {
    testWidgets('letra grande em $size não estoura', (tester) async {
      await open(tester, registered: false, size: size, letter: 2);
      expect(button.hitTestable(), findsOneWidget);
      await close(tester);
    });
  }
}
