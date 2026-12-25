import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/utils/pick_time.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/account/domain/save_data.dart';
import 'package:pump_arena/features/clan/domain/clan_hall.dart';
import 'package:pump_arena/features/clan/presentation/clan_page.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/dungeon_page.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/presentation/pages/position_guide_page.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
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
  Future<bool> allow() async => true;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Celular pequeno com a maior letra do Android, o caso mais apertado.
const _small = Size(320, 568);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  void setScreen(WidgetTester tester, Size size, [double letter = 1]) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final platform = tester.platformDispatcher
      ..textScaleFactorTestValue = letter
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
  }

  /// As medidas só valem com as fontes de verdade carregadas.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
  }

  Future<void> tapSeen(WidgetTester tester, Finder target) async {
    await Scrollable.ensureVisible(target.evaluate().first, alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(target.first);
    await tester.pumpAndSettle();
  }

  Widget page(Widget home) =>
      MaterialApp(theme: AppTheme.darkTheme, home: home);

  RenderParagraph paragraph(WidgetTester tester, Finder text) => tester
      .renderObject(find.descendant(of: text, matching: find.byType(RichText)));

  void expectWhole(WidgetTester tester, List<String> texts) {
    for (final text in texts) {
      final shown = paragraph(tester, find.text(text).first);
      expect(
        shown.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(shown.size.width + 0.5),
        reason: '"$text" tem palavra partida ao meio',
      );
    }
  }

  for (final size in const [Size(891, 411), Size(800, 360), Size(640, 360)]) {
    testWidgets('deitado em ${size.width.round()}, o fim da história rola até '
        'o "Segure para entrar"', (tester) async {
      setScreen(tester, size);
      await tester.pumpWidget(PumpArenaApp(reminders: _NoReminders()));
      await settle(tester);
      await tester.tap(find.text('COMEÇAR'));
      await tester.pumpAndSettle();
      for (var i = 1; i < 5; i++) {
        await tester.tapAt(const Offset(160, 120));
        await tester.pumpAndSettle();
      }
      final label = find.text('Segure para entrar');
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();
      expect(tester.getRect(label).bottom, lessThanOrEqualTo(size.height));
      await tester.tap(label);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget, reason: 'entrou');
    });
  }

  for (final (size, letter) in [
    (const Size(360, 640), 1.0),
    (const Size(411, 891), 1.15),
    (const Size(360, 640), 1.3),
    (_small, 2.0),
  ]) {
    testWidgets('no treino livre, os exercícios ficam em uma linha: '
        '${size.width.round()}, letra $letter', (tester) async {
      setScreen(tester, size, letter);
      await tester.pumpWidget(page(const PositionGuidePage()));
      await settle(tester);
      expectWhole(tester, ['FLEXÃO', 'ABDOMINAL', 'AGACHAMENTO']);
    });
  }

  testWidgets('os andares da torre cabem nas placas com a maior letra', (
    tester,
  ) async {
    setScreen(tester, _small, 2);
    await tester.pumpWidget(
      page(DungeonPage(dungeon: Dungeon.cavernaDosGoblins)),
    );
    await settle(tester);
    // O alto da torre é o mais estreito.
    final count = Dungeon.cavernaDosGoblins.floors.length;
    final top = tester.getRect(find.text('Vença o andar ${count - 1}').first);
    expect(top.left, greaterThan(20 + 280 * 0.16 - 0.1));
    expect(top.right, lessThan(300 - 280 * 0.16 + 0.1));
  });

  testWidgets('o aviso de apagar a conta rola até o fim', (tester) async {
    setScreen(tester, _small, 2);
    await HunterStore().save(const Hunter(name: 'Ana'));
    await tester.pumpWidget(
      PumpArenaApp(reminders: _NoReminders(), accounts: FakeAccounts()),
    );
    await settle(tester);
    await tapSeen(tester, find.text('Caçador'));
    await tapSeen(tester, find.text('Treinos'));
    await tapSeen(tester, find.text('Entrar ou criar conta'));
    await tester.enterText(find.byType(TextField), 'a@exemplo.com');
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('RECEBER CÓDIGO'));
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('Apagar conta'));
    final warning = paragraph(tester, find.textContaining('sem volta'));
    expect(
      warning.size.height,
      greaterThanOrEqualTo(
        warning.getMaxIntrinsicHeight(warning.size.width) - 1,
      ),
      reason: 'o texto inteiro está na área que rola',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Account.delay);
  });

  testWidgets('o aviso de rever o corpo rola até o fim', (tester) async {
    setScreen(tester, _small, 2);
    final accounts = FakeAccounts()
      ..saved = (
        revision: 3,
        data: SaveData({SaveData.hunterKey: '{"name":"Ana"}'}, health: false),
      );
    await tester.pumpWidget(
      PumpArenaApp(reminders: _NoReminders(), accounts: accounts),
    );
    await settle(tester);
    await tapSeen(tester, find.text('Já tenho conta'));
    await tester.enterText(find.byType(TextField), 'a@exemplo.com');
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('RECEBER CÓDIGO'));
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final warning = paragraph(
      tester,
      find.textContaining('números de exemplo'),
    );
    expect(
      warning.size.height,
      greaterThanOrEqualTo(
        warning.getMaxIntrinsicHeight(warning.size.width) - 1,
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Account.delay);
  });

  testWidgets('o mural do clã e o aviso de desfazer cabem com a maior letra', (
    tester,
  ) async {
    setScreen(tester, _small, 2);
    final hall = ClanHall(FakeClans(inClan(me: 'dandara')), onGold: (_) {});
    addTearDown(hall.dispose);
    await tester.pumpWidget(
      page(
        Scaffold(
          body: ClanPage(
            hall: hall,
            card: people[3].card,
            gold: 0,
            onSignIn: null,
            onRetry: () {},
            onTrain: () {},
          ),
        ),
      ),
    );
    await hall.open(people[3].card, const {});
    await settle(tester);
    await tester.tap(find.text('MURAL'));
    // Um pedido que não coubesse derrubaria o teste aqui.
    await settle(tester);
    expect(
      paragraph(tester, find.text('Tomé').first).didExceedMaxLines,
      isFalse,
      reason: 'dá para ler de quem é o pedido',
    );
    await tester.tap(find.bySemanticsLabel('Ajustes do clã'));
    await settle(tester);
    await tapSeen(tester, find.text('Desfazer o clã'));
    final warning = paragraph(tester, find.textContaining('Só você espera'));
    expect(
      warning.size.height,
      greaterThanOrEqualTo(
        warning.getMaxIntrinsicHeight(warning.size.width) - 1,
      ),
    );
  });

  testWidgets('títulos e números não se partem com a maior letra', (
    tester,
  ) async {
    setScreen(tester, _small, 2);
    await HunterStore().save(const Hunter(name: 'Ana'));
    final now = DateTime.now();
    for (var i = 10; i > 0; i--) {
      await ProgressStore().record(
        Workout(
          startedAt: DateTime(now.year, now.month, now.day - i, 9),
          reps: const {Exercise.pushUp: 100},
          cleared: true,
        ),
      );
    }
    await tester.pumpWidget(PumpArenaApp(reminders: _NoReminders()));
    await settle(tester);
    await tapSeen(tester, find.text('Mercado'));
    await settle(tester);
    expectWhole(tester, ['MERCADO', 'OFERTAS DO DIA', 'Escolher sua classe']);
    expect(
      paragraph(tester, find.text('Escolher sua classe')).size.width,
      greaterThan(160),
      reason: 'o preço desce para dar lugar ao nome',
    );
    await tapSeen(tester, find.text('Missões'));
    await settle(tester);
    expectWhole(tester, ['MISSÕES']);
    await tapSeen(tester, find.text('Caçador'));
    await tapSeen(tester, find.text('Atributos'));
    await settle(tester);
    expectWhole(tester, ['Agilidade', 'Resistência', 'Vitalidade']);
    await tapSeen(tester, find.text('Treinos'));
    await settle(tester);
    expectWhole(tester, ['1000', '100']);
  });

  testWidgets('as horas do relógio não se cobrem com a maior letra', (
    tester,
  ) async {
    for (final letter in [1.0, 2.0]) {
      setScreen(tester, _small, letter);
      await tester.pumpWidget(page(const Scaffold()));
      pickTime(
        tester.element(find.byType(Scaffold)),
        22 * 60 + 30,
        help: 'Hora de dormir',
      ).ignore();
      await settle(tester);
      // O mostrador desenha os números sozinho; não há Text para achar.
      final dial = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .firstWhere((painter) => '${painter.runtimeType}' == '_DialPainter');
      final labels = (dial as dynamic).primaryLabels as List<Object?>;
      final sizes = {
        for (final label in labels)
          ((label as dynamic).painter as TextPainter).textScaler.scale(
            ((label as dynamic).painter as TextPainter).text!.style!.fontSize!,
          ),
      };
      // De uma hora à seguinte há uns 27 pontos no anel de dentro.
      expect(sizes.single, letter == 1 ? 16 : closeTo(20.8, 0.01));
      await tester.tap(find.text('Cancelar'));
      await settle(tester);
    }
  });
}
