import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/sample/sample_data.dart';
import 'package:pump_arena/features/food/domain/food.dart';
import 'package:pump_arena/features/food/domain/food_camera.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/food/presentation/pages/food_scan_page.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/market/domain/market.dart';
import 'package:pump_arena/features/market/presentation/pages/market_page.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/missions/domain/routine.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/features/reminders/domain/reminders.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Um celular que responde ao pedido de permissão depois de [wait].
class _Reminders implements ReminderScheduler {
  _Reminders({this.permission = true, this.wait = Duration.zero});

  bool permission;
  final Duration wait;

  /// O que a pessoa responde ao pedido.
  bool answer = true;
  int asked = 0;

  @override
  Future<bool> allowed() async => permission;

  @override
  Future<bool> allow() async {
    asked++;
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return permission = answer;
  }

  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Falha com um erro que não é de câmera.
class _OddCamera implements FoodCamera {
  @override
  Future<void> start() async => throw StateError('inesperado');
  @override
  Widget preview(BuildContext context) => const SizedBox();
  @override
  Future<Set<Food>?> capture() async => null;
  @override
  Future<void> dispose() async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  void setScreen(WidgetTester tester, [Size size = const Size(411, 1600)]) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }

  /// O registro tem movimento sem fim: nada de esperar tudo parar.
  Future<void> advance(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> openReminders(WidgetTester tester, _Reminders reminders) async {
    await tester.pumpWidget(PumpArenaApp(reminders: reminders));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Missões'));
    await tap(tester, find.text('MINHAS'));
  }

  /// Mais opções, Configurações, Refazer registro.
  Future<void> replay(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Mais opções'));
    await advance(tester, 600);
    await tester.tap(find.text('Configurações'));
    await advance(tester, 600);
    await tester.tap(find.text('Refazer registro'));
    await advance(tester, 1200);
  }

  void leaveApp(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void returnToApp(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  group('registro', () {
    testWidgets('voltar durante o sorteio não prende a pessoa', (tester) async {
      setScreen(tester);
      await tester.pumpWidget(
        PumpArenaApp(reminders: _Reminders(), random: Random(1)),
      );
      await advance(tester, 500);
      expect(find.text('Cancelar'), findsNothing);
      await tester.tap(find.text('COMEÇAR'));
      await advance(tester, 600);
      await tester.tap(find.text('Pular'));
      await advance(tester, 700);
      await tester.enterText(find.byType(TextField), 'Ana');
      await tester.pump();
      Future<void> next([String? choice]) async {
        if (choice != null) {
          await tester.tap(find.text(choice));
          await tester.pump();
        }
        await tester.tap(find.text('CONTINUAR'));
        await advance(tester, 600);
      }

      await next();
      await next();
      await next('Criar rotina');
      await next('Já treino');
      await next();
      await next();
      await tester.tap(find.text('REVELAR MINHA CLASSE'));
      await advance(tester, 700);
      await tester.tap(find.byTooltip('Voltar'));
      await advance(tester, 600);
      await next();
      await advance(tester, 6000);
      expect(find.text('SORTEANDO…'), findsNothing);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled,
        isTrue,
      );
    });

    testWidgets('refazer sem querer: dá para cancelar ou voltar', (
      tester,
    ) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await tester.pumpWidget(PumpArenaApp(reminders: _Reminders()));
      await tester.pumpAndSettle();
      for (final leave in [
        () => tester.tap(find.text('Cancelar')),
        () => tester.binding.handlePopRoute(),
      ]) {
        await replay(tester);
        // As configurações fecham sobre uma tela que já saiu.
        expect(tester.takeException(), isNull);
        expect(find.text('COMEÇAR'), findsOneWidget);
        await leave();
        await advance(tester, 1200);
        expect(find.text('CAMPANHA'), findsOneWidget);
      }
      expect((await HunterStore().load())?.name, 'Ana');
    });

    testWidgets('refazer com meta menor cumpre o treino já feito', (
      tester,
    ) async {
      setScreen(tester);
      final now = DateTime.now();
      await HunterStore().save(
        const Hunter(name: 'Ana', experience: Experience.regular),
      );
      await ProgressStore().record(
        Workout(startedAt: now, reps: const {Exercise.pushUp: 15}),
      );
      await tester.pumpWidget(
        PumpArenaApp(reminders: _Reminders(), random: Random(1)),
      );
      await tester.pumpAndSettle();
      await replay(tester);
      await tester.tap(find.text('COMEÇAR'));
      await advance(tester, 600);
      await tester.tap(find.text('Pular'));
      await advance(tester, 700);
      while (find.text('REVELAR MINHA CLASSE').evaluate().isEmpty) {
        final beginner = find.text(Experience.beginner.label);
        if (beginner.evaluate().isNotEmpty) await tester.tap(beginner);
        await tester.pump();
        await tester.tap(find.text('CONTINUAR'));
        await advance(tester, 600);
      }
      await tester.tap(find.text('REVELAR MINHA CLASSE'));
      await advance(tester, 5000);
      while (find.text('Conhecer o app antes').evaluate().isEmpty) {
        await tester.tap(find.byType(ElevatedButton));
        await advance(tester, 1500);
      }
      await tester.tap(find.text('Conhecer o app antes'));
      await advance(tester, 1000);
      expect((await ProgressStore().load()).day(now).workoutDone, isTrue);
    });
  });

  group('lembretes', () {
    testWidgets('vindos da conta: o painel diz que falta permissão', (
      tester,
    ) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await ProgressStore().saveRoutine(
        const Routine().withReminders(const Reminders(water: true)),
      );
      final reminders = _Reminders(permission: false)..answer = false;
      await openReminders(tester, reminders);
      final notice = find.textContaining('Falta a permissão');
      expect(notice, findsOneWidget);
      expect(reminders.asked, 0, reason: 'nada se abre sozinho');

      // Negou: o aviso fica e diz onde resolver.
      await tap(tester, find.text('Permitir avisos'));
      expect(reminders.asked, 1);
      expect(find.textContaining('Libere as notificações'), findsOneWidget);
      expect(notice, findsOneWidget);

      // Liberou nas configurações e voltou.
      leaveApp(tester);
      reminders.permission = true;
      returnToApp(tester);
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
    });

    testWidgets('o aviso de permissão cabe em tela pequena', (tester) async {
      setScreen(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await ProgressStore().saveRoutine(
        const Routine().withReminders(const Reminders(sleep: true)),
      );
      await openReminders(tester, _Reminders(permission: false));
      await tap(tester, find.text('Permitir avisos'));
      expect(find.text('Permitir avisos'), findsNothing);
    });

    testWidgets('com tudo desligado, a falta de permissão não aparece', (
      tester,
    ) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await openReminders(tester, _Reminders(permission: false));
      expect(find.textContaining('Falta a permissão'), findsNothing);
    });

    testWidgets('ligar dois seguidos liga os dois', (tester) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await openReminders(
        tester,
        _Reminders(wait: const Duration(milliseconds: 150)),
      );
      await tester.tap(find.byType(Switch).at(1));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byType(Switch).at(2));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final saved = (await ProgressStore().load()).routine.reminders;
      expect((saved.water, saved.sleep), (true, true));
    });
  });

  group('virada do dia', () {
    late DateTime now;
    setUp(() => now = DateTime(2026, 12, 23, 23, 58));

    Future<void> openMissions(WidgetTester tester) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Ana'));
      final store = ProgressStore();
      await store.saveRoutine(const Routine().addTask('Ler'));
      await store.log(
        now,
        (_) => const DayLog(
          habits: {Habit.water: 8, Habit.sleep: 1},
        ).toggleTask('Ler'),
      );
      await tester.pumpWidget(
        PumpArenaApp(reminders: _Reminders(), now: () => now),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Missões'));
      expect(find.textContaining('8 de 8 copos'), findsOneWidget);
    }

    testWidgets('com o app aberto, Missões passa ao dia novo', (tester) async {
      await openMissions(tester);
      expect(find.byTooltip('Desmarcar Ler'), findsOneWidget);
      now = DateTime(2026, 12, 24);
      await tester.pump(const Duration(minutes: 2));
      expect(find.textContaining('0 de 8 copos'), findsOneWidget);
      expect(find.byTooltip('Desmarcar Ler'), findsNothing);
      expect((await ProgressStore().load()).day(now).tasks, isEmpty);

      // E de novo na meia-noite seguinte.
      await ProgressStore().log(now, (day) => day.change(Habit.water, 3));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 de 8 copos'), findsOneWidget);
      now = DateTime(2026, 12, 25);
      await tester.pump(const Duration(days: 1));
      expect(find.textContaining('0 de 8 copos'), findsOneWidget);
    });

    testWidgets('Alimentação larga as refeições de ontem', (tester) async {
      await openMissions(tester);
      await ProgressStore().log(
        now,
        (day) => day.addMeal(Meal(at: now, label: 'Janta', protein: 7), 100),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.textContaining('g de proteína'));
      expect(find.text('Janta'), findsOneWidget);
      leaveApp(tester);
      now = DateTime(2026, 12, 24, 8);
      returnToApp(tester);
      await tester.pumpAndSettle();
      expect(find.text('Janta'), findsNothing);
    });

    testWidgets('comprar uma oferta de ontem não desfaz as de hoje', (
      tester,
    ) async {
      setScreen(tester);
      // Só o mercado muda, como a casca faz à meia-noite.
      final market = ValueNotifier(Sample.marketOn(now).openChest());
      addTearDown(market.dispose);
      final deal = market.value.deals.first;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<Market>(
              valueListenable: market,
              builder: (_, value, _) => MarketPage(
                market: value,
                avatar: const Avatar(),
                onChanged: (changed) => market.value = changed,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(deal.item.name));
      final today = Sample.marketOn(DateTime(2026, 12, 24), market.value);
      market.value = today;
      expect(today.deals, isNot(contains(deal)));
      await tap(tester, find.text('COMPRAR POR ${deal.price}'));
      expect(market.value, same(today));
      expect(find.textContaining('já saiu'), findsOneWidget);
    });
  });

  testWidgets('baixar a meta para o que já comeu cumpre a missão', (
    tester,
  ) async {
    setScreen(tester);
    await HunterStore().save(const Hunter(name: 'Ana'));
    final store = ProgressStore();
    final now = DateTime.now();
    await store.saveRoutine(const Routine().withProtein(105));
    await store.log(
      now,
      (day) => day.addMeal(Meal(at: now, label: 'Janta', protein: 100), 105),
    );
    await tester.pumpWidget(PumpArenaApp(reminders: _Reminders()));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Missões'));
    await tap(tester, find.textContaining('g de proteína'));
    expect(find.textContaining('Faltam 5 g'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tap(tester, find.byTooltip('Menos meta'));
      expect(find.textContaining('Missão cumprida'), findsOneWidget);
    }
  });

  testWidgets('câmera da comida: erro inesperado também avisa', (tester) async {
    setScreen(tester);
    await tester.pumpWidget(
      MaterialApp(home: FoodScanPage(camera: _OddCamera())),
    );
    await tester.pumpAndSettle();
    expect(find.text('A câmera não respondeu.'), findsOneWidget);
    expect(find.text('Voltar e escolher na lista'), findsOneWidget);
  });
}
