import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:pump_arena/features/opening/app_opening_page.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Para ver a abertura quadro a quadro:
/// flutter test --dart-define=SCREENSHOTS=/pasta
const _outputDir = String.fromEnvironment('SCREENSHOTS');

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<int Function()> open(
    WidgetTester tester, {
    Size size = const Size(411, 891),
    bool still = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var done = 0;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: still),
            child: AppOpeningPage(onDone: () => done++),
          ),
        ),
      );
      await GoogleFonts.pendingFonts();
      await precacheImage(
        const AssetImage('assets/game/story/4-torre.webp'),
        tester.element(find.byType(AppOpeningPage)),
      );
    });
    await tester.pump();
    return () => done;
  }

  testWidgets('abertura termina sozinha, uma vez só', (tester) async {
    final done = await open(tester);
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('PUMP ARENA'), findsOneWidget);
    expect(done(), 0);
    await tester.pumpAndSettle();
    expect(done(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('um toque pula a abertura', (tester) async {
    final done = await open(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(100, 100));
    expect(done(), 1);
    await tester.pumpAndSettle();
    expect(done(), 1);
  });

  testWidgets('sem animação para quem pediu menos movimento', (tester) async {
    final done = await open(tester, still: true);
    expect(done(), 1);
  });

  testWidgets('depois da abertura vem o app', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.pumpWidget(const PumpArenaApp(opening: true));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(AppOpeningPage), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
    await tester.tapAt(const Offset(100, 100));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AppOpeningPage), findsNothing);
    expect(find.byType(OnboardingPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final (name, size) in [
    ('abertura', const Size(411, 891)),
    ('abertura-deitada', const Size(891, 411)),
    ('abertura-pequena', const Size(320, 480)),
  ]) {
    testWidgets('quadros da $name', (tester) async {
      await open(tester, size: size);
      final page = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      // 30 por segundo.
      for (var i = 0; i < 104; i++) {
        await tester.runAsync(() async {
          final image = await page.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ImageByteFormat.png);
          final file = File('$_outputDir/$name/${'$i'.padLeft(3, '0')}.png');
          await file.create(recursive: true);
          await file.writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pump(const Duration(microseconds: 33333));
      }
      await tester.pumpAndSettle();
    }, skip: _outputDir.isEmpty);
  }
}
