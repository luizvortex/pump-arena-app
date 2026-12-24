import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';
import 'package:pump_arena/features/clan/presentation/pages/crest_editor_page.dart';
import 'package:pump_arena/features/clan/presentation/widgets/crest_view.dart';

/// Para salvar as telas em imagem:
/// flutter test --update-goldens --dart-define=SCREENSHOTS=/pasta test/screens
const _outputDir = String.fromEnvironment('SCREENSHOTS');

const _sizes = {
  'normal': (Size(411, 891), 1.0),
  'pequena': (Size(360, 640), 1.3),
  'deitada': (Size(891, 411), 1.0),
};

const _initial = Crest(
  symbol: CrestSymbol.wolf,
  field: CrestField.bend,
  frame: CrestFrame.gold,
  colorA: CrestColor.crimson,
  colorB: CrestColor.coal,
);

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  void setScreen(
    WidgetTester tester, [
    String name = 'normal',
    bool still = false,
  ]) {
    final (size, scale) = _sizes[name]!;
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    final platform = tester.platformDispatcher
      ..textScaleFactorTestValue = scale;
    addTearDown(platform.clearTextScaleFactorTestValue);
    if (still) {
      platform.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(platform.clearAccessibilityFeaturesTestValue);
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_outputDir.isEmpty) return;
    await tester.runAsync(() async {
      await GoogleFonts.pendingFonts();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    // Em teste, sombras viram blocos pretos; na imagem queremos as reais.
    debugDisableShadows = false;
    unawaited(tester.binding.reassembleApplication());
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(File('$_outputDir/$name.png').absolute.uri),
    );
    debugDisableShadows = true;
  }

  /// Abre o editor por cima de outra tela; o futuro é o que ele devolve.
  Future<Future<Crest?>> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const Scaffold(),
      ),
    );
    final result = tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<Crest>(
            builder: (_) => const CrestEditorPage(initial: _initial),
          ),
        );
    await tester.pumpAndSettle();
    return result;
  }

  /// O brasão grande, que é sempre o primeiro da tela.
  Crest shown(WidgetTester tester) =>
      tester.widget<CrestView>(find.byType(CrestView).first).crest;

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('troca cada peça e devolve o brasão ao salvar', (tester) async {
    final semantics = tester.ensureSemantics();
    setScreen(tester);
    final result = await open(tester);
    expect(shown(tester), _initial);

    await choose(tester, find.text('Redondo'));
    await openTab(tester, 'CAMPO');
    await choose(tester, find.text('Chevron'));
    await openTab(tester, 'SÍMBOLO');
    await choose(tester, find.text('Árvore'));
    await openTab(tester, 'MOLDURA');
    await choose(tester, find.text('Gelo'));
    await openTab(tester, 'CORES');
    await choose(tester, find.bySemanticsLabel('Campo: Azul'));
    await choose(tester, find.bySemanticsLabel('Segunda cor: Marinho'));
    await choose(tester, find.bySemanticsLabel('Símbolo: Ouro'));

    const expected = Crest(
      shape: CrestShape.round,
      field: CrestField.chevron,
      symbol: CrestSymbol.tree,
      frame: CrestFrame.ice,
      colorA: CrestColor.blue,
      colorB: CrestColor.navy,
      colorC: CrestColor.gold,
    );
    expect(shown(tester), expected);
    expect(find.bySemanticsLabel(expected.description), findsOneWidget);
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(await result, expected);
    semantics.dispose();
  });

  testWidgets('sorteia outro brasão', (tester) async {
    setScreen(tester);
    final result = await open(tester);
    await tester.tap(find.text('Sortear'));
    await tester.pumpAndSettle();
    final drawn = shown(tester);
    expect(drawn, isNot(_initial));
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(await result, drawn);
  });

  testWidgets('voltar sem salvar não devolve nada', (tester) async {
    setScreen(tester);
    final result = await open(tester);
    await choose(tester, find.text('Redondo'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('campo liso esconde a segunda cor', (tester) async {
    setScreen(tester);
    await open(tester);
    await openTab(tester, 'CAMPO');
    await choose(tester, find.text('Liso'));
    await openTab(tester, 'CORES');
    expect(find.textContaining('Segunda cor'), findsNothing);
  });

  // Estouro de layout já derruba o teste sozinho.
  for (final name in _sizes.keys) {
    testWidgets('tudo cabe na tela $name, sem animação', (tester) async {
      setScreen(tester, name, true);
      final result = await open(tester);
      for (final (i, tab) in const [
        'FORMA',
        'CAMPO',
        'SÍMBOLO',
        'MOLDURA',
        'CORES',
      ].indexed) {
        await openTab(tester, tab);
        await shot(tester, 'brasao-$name-$i');
      }
      // Com as animações desligadas, a troca é na hora.
      await tester.tap(find.text('Sortear'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(shown(tester), isNot(_initial));
      final drawn = shown(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('SALVAR'));
      await tester.pumpAndSettle();
      expect(await result, drawn);
    });
  }
}
