import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/floating_portal.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';
import 'package:pump_arena/features/ranked/presentation/pages/ranked_path_page.dart';

const _folder = String.fromEnvironment('SCREENSHOTS');

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<void> shot(WidgetTester tester, String name) async {
    if (_folder.isEmpty) return;
    await tester.runAsync(() async {
      for (final image in find.byType(Image).evaluate()) {
        await precacheImage((image.widget as Image).image, image);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(File('$_folder/$name.png').absolute.uri),
    );
  }

  Future<void> show(
    WidgetTester tester,
    Ranked ranked, {
    Exercise mode = Exercise.pushUp,
    int? from,
    Size size = const Size(411, 891),
    double scale = 1,
    bool still = false,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: still,
          ),
          child: child!,
        ),
        home: RankedPathPage(ranked, mode: mode, from: from),
      ),
    );
  }

  /// Está dentro da tela, e não só montado fora dela.
  void seen(WidgetTester tester, String text) {
    final area = tester.getRect(find.text(text));
    final screen = Offset.zero & tester.getSize(find.byType(MaterialApp));
    expect(screen.contains(area.topLeft), isTrue, reason: '$text $area');
    expect(screen.contains(area.bottomRight), isTrue, reason: '$text $area');
  }

  testWidgets('abre no andar da pessoa, com os trancados em sombra', (
    tester,
  ) async {
    await show(tester, const Ranked(runes: 655));
    await tester.pumpAndSettle();
    seen(tester, 'Você · 655');
    seen(tester, 'ANDAR 4');
    seen(tester, 'Você está aqui');
    seen(tester, 'Faltam 25');
    expect(find.text('Recebido'), findsWidgets);
    await shot(tester, 'w1-atual');

    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    seen(tester, 'Abre com 800 runas');
    expect(find.byIcon(Icons.lock_rounded), findsWidgets);
    await shot(tester, 'w2-trancado');

    await tester.drag(find.byType(ListView), const Offset(0, 9000));
    await tester.pumpAndSettle();
    seen(tester, 'TOPO');
    await tester.drag(find.byType(ListView), const Offset(0, -9000));
    await tester.pumpAndSettle();
    seen(tester, 'ANDAR 1');
    expect(find.text('Conquistado'), findsWidgets);
  });

  for (final (name, size, scale) in const [
    ('pequena', Size(320, 568), 1.5),
    ('letra-enorme', Size(360, 640), 2.0),
    ('deitada', Size(891, 411), 1.0),
  ]) {
    testWidgets('cabe na tela $name', (tester) async {
      await show(
        tester,
        const Ranked(runes: 790),
        mode: Exercise.sitUp,
        size: size,
        scale: scale,
      );
      await tester.pumpAndSettle();
      seen(tester, 'Você · 790');
      await shot(tester, 'w3-$name');
    });
  }

  for (final runes in [0, 200, 1800, 2000]) {
    testWidgets('com $runes runas a pessoa aparece', (tester) async {
      await show(tester, Ranked(runes: runes), mode: Exercise.squat);
      await tester.pumpAndSettle();
      seen(tester, 'Você · $runes');
      await shot(tester, 'w4-$runes');
    });
  }

  testWidgets('cada andar tem a sua arena, e o topo se acende', (tester) async {
    await show(tester, const Ranked(runes: 2000));
    await tester.pumpAndSettle();
    final scroll = tester.widget<ListView>(find.byType(ListView)).controller!;
    for (var i = 0; i < Ranked.floors; i++) {
      scroll.jumpTo(170 + 838.0 * i);
      await tester.pump();
      seen(tester, 'ANDAR ${i + 1}');
      await shot(tester, 'w6-andar-${i + 1}');
    }
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    seen(tester, 'TOPO');
    await shot(tester, 'w6-topo');
  });

  testWidgets('a vitória abre o andar', (tester) async {
    await show(tester, const Ranked(runes: 810), from: 780);
    await tester.pump();
    seen(tester, 'Você · 780');
    seen(tester, 'Abre com 800 runas');
    expect(find.text('Novo andar aberto'), findsNothing);
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i == 14 || i == 17) await shot(tester, 'w5-abrindo-$i');
    }
    await tester.pumpAndSettle();
    seen(tester, 'Você · 810');
    seen(tester, 'Novo andar aberto');
    final spiders = tester
        .widgetList<TowerFloor>(find.byType(TowerFloor))
        .where((floor) => floor.place == PortalPlace.spiders);
    expect(spiders, isNotEmpty);
    expect(spiders.every((floor) => floor.open == 1), isTrue);
    await shot(tester, 'w5-aberto');
  });

  testWidgets('sem animações, o andar já aparece aberto', (tester) async {
    await show(tester, const Ranked(runes: 810), from: 780, still: true);
    expect(tester.hasRunningAnimations, isFalse);
    seen(tester, 'Novo andar aberto');
    seen(tester, 'Você · 810');
  });
}
