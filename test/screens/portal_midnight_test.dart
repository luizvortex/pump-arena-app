import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/combat/domain/battle_rule.dart';
import 'package:pump_arena/features/dungeon/data/daily_portal_store.dart';
import 'package:pump_arena/features/dungeon/domain/daily_portal.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/daily_portal_page.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/daily_portal_card.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/enemy_pips.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/presentation/pages/position_guide_page.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  // Com as fontes de verdade: a de teste é mais larga e enganaria.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppTheme.darkTheme;
    await GoogleFonts.pendingFonts();
  });

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  final before = DateTime(2026, 12, 24, 23, 59, 30);
  final after = DateTime(2026, 12, 25, 0, 0, 20);

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(360, 800),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.darkTheme, home: page));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> go(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('cartão vencido abre o portal de hoje', (tester) async {
    var now = before;
    await show(tester, Scaffold(body: DailyPortalCard(clock: () => now)));
    now = after;
    await tester.tap(find.byType(InkWell).first);
    await go(tester);
    final page = tester.widget<DailyPortalPage>(find.byType(DailyPortalPage));
    expect(page.portal.day, DateTime.utc(2026, 12, 25));
    await end(tester);
  });

  testWidgets('na tela do portal, o de ontem não abre mais', (tester) async {
    var now = before;
    final yesterday = DailyPortal.of(before), today = DailyPortal.of(after);
    await DailyPortalStore().save(yesterday, 1);
    await show(tester, DailyPortalPage(portal: yesterday, clock: () => now));
    expect(find.text('CONTINUAR'), findsOneWidget);
    now = after;
    await tester.tap(find.text('CONTINUAR'));
    await go(tester);
    expect(find.byType(PositionGuidePage), findsNothing);
    expect(find.text(today.rule.title.toUpperCase()), findsOneWidget);

    await tester.tap(find.text('ENTRAR NO PORTAL'));
    await go(tester);
    final guide = tester.widget<PositionGuidePage>(
      find.byType(PositionGuidePage),
    );
    expect(guide.dungeon!.day, today.day);
    expect(guide.startAt, 0);
    await end(tester);
  });

  testWidgets('deixada aberta, a tela troca de portal sozinha', (tester) async {
    var now = before;
    final today = DailyPortal.of(after);
    await show(
      tester,
      DailyPortalPage(portal: DailyPortal.of(before), clock: () => now),
    );
    now = after;
    await tester.pump(const Duration(seconds: 40));
    await go(tester);
    expect(find.text(today.rule.title.toUpperCase()), findsOneWidget);
    await end(tester);
  });

  testWidgets('quem ainda se posicionava volta e vê o portal novo', (
    tester,
  ) async {
    var now = before;
    await show(
      tester,
      DailyPortalPage(
        portal: DailyPortal.of(before),
        clock: () => now,
        demo: true,
      ),
    );
    await tester.tap(find.text('ENTRAR NO PORTAL'));
    await go(tester);
    now = after;
    await tester.tap(find.text('ESTOU PRONTO'));
    await go(tester);
    expect(find.byType(WorkoutPage), findsNothing);
    expect(find.byType(DailyPortalPage), findsOneWidget);
    await end(tester);
  });

  testWidgets('quem já lutava na virada termina no portal de ontem', (
    tester,
  ) async {
    var now = before;
    final yesterday = DailyPortal.of(before);
    await show(
      tester,
      DailyPortalPage(portal: yesterday, clock: () => now, demo: true),
    );
    await tester.tap(find.text('ENTRAR NO PORTAL'));
    await go(tester);
    await tester.tap(find.text('ESTOU PRONTO'));
    await go(tester);
    now = after;
    await tester.pump(const Duration(seconds: 40));
    final fight = tester.widget<WorkoutPage>(find.byType(WorkoutPage));
    expect(fight.run!.dungeon.day, yesterday.day);
    fight.onDefeated!(yesterday.enemies);
    await tester.pump();
    final store = DailyPortalStore(scope: 'demonstracao');
    expect(await store.load(yesterday), yesterday.enemies);
    // A tela de baixo já é a de hoje, com outra contagem.
    expect(find.text('ENTRAR NO PORTAL', skipOffstage: false), findsOneWidget);
    await end(tester);
  });

  for (final exercise in Exercise.values) {
    testWidgets('horda de ${exercise.plural} cabe no alto da tela', (
      tester,
    ) async {
      var day = DateTime(2026, 12, 24);
      var portal = DailyPortal.of(day);
      while (portal.rule != BattleRule.horde || portal.exercise != exercise) {
        day = DateTime(day.year, day.month, day.day + 1);
        portal = DailyPortal.of(day);
      }
      for (final size in const [
        Size(320, 640),
        Size(360, 800),
        Size(412, 915),
        Size(640, 360),
      ]) {
        await show(
          tester,
          WorkoutPage(
            source: SimulatedPoseSource(exercise: () => exercise),
            run: DungeonRun(portal.dungeon, random: Random(1)),
            record: false,
          ),
          size: size,
        );
        expect(tester.takeException(), isNull, reason: '$size');
        expect(find.textContaining('HORDA'), findsWidgets);
        expect(
          tester.getRect(find.byType(EnemyPips)).right,
          lessThanOrEqualTo(size.width - 24),
        );
        // Quem já cabia segue com os losangos.
        expect(
          find.text('1 de ${portal.enemies}'),
          exercise == Exercise.pushUp ? findsOneWidget : findsNothing,
        );
        await end(tester);
      }
    });
  }
}
