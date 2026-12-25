import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/presentation/duel_flow.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('duelo de ponta a ponta com rival simulado', (tester) async {
    tester.view.physicalSize = const ui.Size(411, 891);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final screen = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pump_arena/screen'),
      (call) async {
        screen.add(call.arguments);
        return null;
      },
    );
    var now = DateTime(2026, 12, 24, 12);
    final flow = DuelFlow(
      hunter: const Hunter(name: 'Luiz'),
      training: TrainingDuelGateway(now: () => now),
      now: () => now,
      openSource: (exercise) => SimulatedPoseSource(exercise: () => exercise),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => flow.open(context, exercise: Exercise.squat),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    Future<void> until(Finder finder, {int seconds = 90}) async {
      for (var i = 0; i < seconds * 10 && finder.evaluate().isEmpty; i++) {
        now = now.add(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsOneWidget);
    }

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TREINAR COM RIVAL SIMULADO'));
    await until(find.text('DUELAR DE NOVO'));
    await tester.pumpAndSettle();
    expect(find.text('Treino: não vale runas'), findsOneWidget);
    // Da busca ao fim do duelo sem apagar; no resultado, solta.
    expect(screen, [true, false]);

    // Outro duelo, sem passar pela escolha.
    await tester.tap(find.text('DUELAR DE NOVO'));
    await until(find.text('PREPARANDO RIVAL'));
    // O resultado anterior termina de sair da tela.
    await tester.pump(const Duration(seconds: 1));
    await until(find.text('DUELAR DE NOVO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('TREINAR COM RIVAL SIMULADO'), findsOneWidget);
  });
}
