import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/utils/pick_time.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _NoReminders implements ReminderScheduler {
  @override
  Future<bool> allowed() async => true;
  @override
  Future<bool> allow() async => true;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  for (final locale in const [Locale('pt', 'BR'), Locale('en', 'US')]) {
    Future<BuildContext> open(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(411, 891);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localesTestValue = [locale];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await tester.pumpWidget(PumpArenaApp(reminders: _NoReminders()));
      await tester.pumpAndSettle();
      return tester.element(find.text('Jogar'));
    }

    testWidgets('celular em $locale: o que o sistema escreve sai em '
        'português', (tester) async {
      final context = await open(tester);
      final words = MaterialLocalizations.of(context);
      expect(words.copyButtonLabel, 'Copiar');
      expect(words.pasteButtonLabel, 'Colar');
      expect(words.modalBarrierDismissLabel, 'Dispensar');
      expect(words.remainingTextFieldCharacterCount(3), contains('restantes'));
      expect(
        words.formatFullDate(DateTime(2026, 3, 2)),
        'segunda-feira, 2 de março de 2026',
      );
      expect(CupertinoLocalizations.of(context).copyButtonLabel, 'Copiar');

      await tester.tap(find.text('Portais'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Voltar'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
    });

    testWidgets('celular em $locale: o relógio fala português', (tester) async {
      final handle = tester.ensureSemantics();
      final context = await open(tester);
      pickTime(context, 22 * 60 + 30, help: 'Hora de dormir').ignore();
      await tester.pumpAndSettle();
      expect(find.text('Hora de dormir'), findsOneWidget);
      expect(find.semantics.byValue('Selecione as horas 22'), findsOne);
      expect(find.semantics.byValue('Selecione os minutos 30'), findsOne);
      handle.dispose();
    });
  }
}
