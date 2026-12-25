import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/features/settings/domain/legal_text.dart';
import 'package:pump_arena/features/settings/presentation/pages/legal_page.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_accounts.dart';

/// Para salvar as telas em imagem:
/// flutter test --update-goldens --dart-define=SCREENSHOTS=/pasta test/screens
const _outputDir = String.fromEnvironment('SCREENSHOTS');

class _Reminders implements ReminderScheduler {
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> allow() async => true;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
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

  const portrait = Size(411, 891);
  const small = Size(320, 568);
  const landscape = Size(640, 360);

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
  }

  void screen(WidgetTester tester, [Size size = portrait, double letter = 1]) {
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

  Future<void> tap(WidgetTester tester, Finder target) async {
    await Scrollable.ensureVisible(target.evaluate().first, alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(target.first);
    await settle(tester);
  }

  /// Abre o app e entra nas configurações pelo menu.
  Future<void> open(WidgetTester tester, {FakeAccounts? accounts}) async {
    await HunterStore().save(const Hunter(name: 'Ana'));
    await tester.pumpWidget(
      PumpArenaApp(reminders: _Reminders(), accounts: accounts),
    );
    await settle(tester);
    await tap(tester, find.bySemanticsLabel('Mais opções'));
    await tap(tester, find.text('Configurações'));
    expect(find.text('CONFIGURAÇÕES'), findsOneWidget);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Account.delay);
  }

  FakeAccounts signedIn() =>
      FakeAccounts()..user = (id: 'ana', email: 'ana@exemplo.com');

  /// Rola a página de texto até o fim e confere a última linha.
  Future<void> readToEnd(WidgetTester tester, LegalText legal) async {
    for (final section in legal.sections) {
      expect(find.text(section.title.toUpperCase()), findsOneWidget);
    }
    final last = find.text(legal.sections.last.lines.last);
    final page = find.descendant(
      of: find.byType(LegalPage),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(page.first).position;
    for (var i = 0; i < 200 && position.extentAfter > 0; i++) {
      await tester.drag(page.first, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    final height = tester.view.physicalSize.height / 2;
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(height));
    expect(last.hitTestable(), findsOneWidget);
  }

  testWidgets('sair da conta pede confirmação, e cancelar não sai', (
    tester,
  ) async {
    screen(tester);
    final accounts = signedIn();
    await open(tester, accounts: accounts);
    expect(find.text('ana@exemplo.com'), findsOneWidget);
    expect(find.textContaining('A conta guarda seu e-mail'), findsOneWidget);
    await shot(tester, 'configuracoes-com-conta');

    await tap(tester, find.text('Sair da conta'));
    expect(find.text('Sair da conta?'), findsOneWidget);
    await shot(tester, 'configuracoes-sair');
    await tester.tap(find.text('Cancelar'));
    await settle(tester);
    expect(accounts.user, isNotNull);
    expect(find.text('ana@exemplo.com'), findsOneWidget);

    await tap(tester, find.text('Sair da conta'));
    await tester.tap(find.text('Sair'));
    await settle(tester);
    expect(accounts.user, isNull);
    expect(find.text('Entrar ou criar conta'), findsOneWidget);
    expect(find.text('Sair da conta'), findsNothing);
    expect(find.textContaining('Fora da conta'), findsOneWidget);
    expect((await HunterStore().load())?.name, 'Ana');
    await close(tester);
  });

  testWidgets('com conta, dali se chega a copiar os dados e apagar a conta', (
    tester,
  ) async {
    screen(tester);
    await open(tester, accounts: signedIn());
    await tap(tester, find.text('ana@exemplo.com'));
    expect(find.text('Copiar todos os meus dados'), findsOneWidget);
    expect(find.text('Apagar conta'), findsOneWidget);
    await close(tester);
  });

  testWidgets('sem conta, dali se entra', (tester) async {
    screen(tester);
    await open(tester, accounts: FakeAccounts());
    expect(find.text('Sair da conta'), findsNothing);
    await shot(tester, 'configuracoes-sem-conta');
    await tap(tester, find.text('Entrar ou criar conta'));
    expect(find.text('RECEBER CÓDIGO'), findsOneWidget);
    await close(tester);
  });

  testWidgets('sem servidor, diz que tudo fica no aparelho', (tester) async {
    screen(tester);
    await open(tester);
    expect(find.text('Tudo fica neste aparelho'), findsOneWidget);
    expect(find.text('Entrar ou criar conta'), findsNothing);
    expect(find.text('Sair da conta'), findsNothing);
    await shot(tester, 'configuracoes-sem-servidor');
  });

  testWidgets('os lembretes mudam dali e ficam guardados', (tester) async {
    screen(tester);
    await open(tester);
    await tap(tester, find.text('Lembretes'));
    expect(find.text('LEMBRETES'), findsOneWidget);
    await shot(tester, 'lembretes');
    final water = find.descendant(
      of: find.bySemanticsLabel('Lembrete: Água'),
      matching: find.byType(Switch),
    );
    final before = (await ProgressStore().load()).routine.reminders.water;
    await tap(tester, water);
    expect(
      (await ProgressStore().load()).routine.reminders.water,
      isNot(before),
    );
    expect(tester.widget<Switch>(water).value, isNot(before));
  });

  testWidgets('refazer registro sai das configurações', (tester) async {
    screen(tester);
    await open(tester);
    await tap(tester, find.text('Refazer registro'));
    expect(find.text('CONFIGURAÇÕES'), findsNothing);
    expect(find.text('COMEÇAR'), findsOneWidget);
  });

  for (final (name, link, legal) in [
    ('privacidade', 'Política de privacidade', LegalText.privacy),
    ('termos', 'Termos de uso', LegalText.terms),
  ]) {
    testWidgets('$link abre, rola até o fim e volta', (tester) async {
      screen(tester);
      await open(tester);
      await tap(tester, find.text(link));
      expect(find.text(legal.highlight), findsOneWidget);
      await shot(tester, name);
      await readToEnd(tester, legal);
      await shot(tester, '$name-fim');
      await tester.tap(find.bySemanticsLabel('Voltar'));
      await settle(tester);
      expect(find.text('CONFIGURAÇÕES'), findsOneWidget);
    });

    testWidgets('$link inteira, em uma imagem', (tester) async {
      screen(tester, const Size(411, 3600));
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: LegalPage(legal),
        ),
      );
      await settle(tester);
      await shot(tester, '$name-inteira');
    }, skip: _outputDir.isEmpty);
  }

  // Um texto que não coubesse derrubaria o teste.
  for (final (size, letter, name) in [
    (small, 2.0, 'letra-grande'),
    (landscape, 1.0, 'deitada'),
    (landscape, 2.0, 'deitada-letra-grande'),
  ]) {
    testWidgets('configurações e textos cabem: $name', (tester) async {
      screen(tester, size, letter);
      await open(tester, accounts: signedIn());
      await shot(tester, 'configuracoes-$name');
      await Scrollable.ensureVisible(
        find.text(LegalText.promise).evaluate().first,
      );
      await tester.pumpAndSettle();
      await shot(tester, 'configuracoes-$name-2');
      for (final label in ['Lembretes', 'Refazer registro', 'Sair da conta']) {
        await Scrollable.ensureVisible(
          find.text(label).evaluate().first,
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      for (final (link, legal) in [
        ('Política de privacidade', LegalText.privacy),
        ('Termos de uso', LegalText.terms),
      ]) {
        await tap(tester, find.text(link));
        await shot(
          tester,
          '${link == 'Termos de uso' ? 'termos' : 'privacidade'}-$name',
        );
        await readToEnd(tester, legal);
        await tester.tap(find.bySemanticsLabel('Voltar'));
        await settle(tester);
      }
      await tap(tester, find.text('Lembretes'));
      await shot(tester, 'lembretes-$name');
      await close(tester);
    });
  }

  testWidgets('leitor de tela e tamanho dos toques', (tester) async {
    final semantics = tester.ensureSemantics();
    screen(tester);
    await open(tester, accounts: signedIn());
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(
      tester.getSemantics(find.text('Termos de uso')),
      matchesSemantics(
        label: 'Termos de uso\nSaúde, respeito e regras do jogo',
        isButton: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
    await close(tester);
  });
}
