import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/combat/domain/combat_engine.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_source.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:pump_arena/main.dart';

/// Para salvar as telas em imagem:
/// flutter test --dart-define=SCREENSHOTS=/pasta test/screens
const _outputDir = String.fromEnvironment('SCREENSHOTS');

class _FailingSource implements PoseSource {
  _FailingSource(this.error);

  PoseSourceError? error;
  int stops = 0;

  @override
  Stream<PoseFrame> get frames => const Stream.empty();
  @override
  Future<void> start() async {
    if (error case final e?) throw PoseSourceException(e);
  }

  @override
  Future<void> stop() async => stops++;
  @override
  Future<void> dispose() async {}
}

/// Sorteios combinados, para o teste escolher quando sai crítico.
class _Rolls implements Random {
  _Rolls(this._values);

  final List<double> _values;
  int _next = 0;

  @override
  double nextDouble() => _values[_next++ % _values.length];
  @override
  bool nextBool() => throw UnimplementedError();
  @override
  int nextInt(int max) => throw UnimplementedError();
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // O ambiente de teste não carrega a fonte de ícones sozinho.
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<void> setScreen(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_outputDir.isEmpty) return;
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
      await GoogleFonts.pendingFonts();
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

  Future<void> advance(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  const portrait = Size(411, 891);

  /// Deixa o Flame carregar a imagem do inimigo, que usa tempo real.
  Future<void> loadSprites(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
  }

  Widget battlePage(Random random, {double aspectRatio = 2 / 3}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    home: WorkoutPage(
      source: SimulatedPoseSource(aspectRatio: aspectRatio),
      combat: CombatEngine(Enemy.goblinBatedor, random: random),
    ),
  );

  testWidgets('do início à vitória', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(const PumpArenaApp());
    await shot(tester, '1-inicio');

    await tester.tap(find.text('Ver demonstração sem câmera'));
    await tester.pumpAndSettle();
    await shot(tester, '2-posicionamento');

    await tester.tap(find.text('ESTOU PRONTO'));
    await advance(tester, 10500);
    await tester.pumpAndSettle();
    expect(find.text('VITÓRIA!'), findsOneWidget);
    await shot(tester, '4-vitoria');

    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.text('ENFRENTAR O GOBLIN'), findsOneWidget);
  });

  testWidgets('luta: dano, crítico e queda do goblin', (tester) async {
    await setScreen(tester, portrait);
    // Só o primeiro golpe é crítico.
    await tester.pumpWidget(battlePage(_Rolls([0, 0.9])));
    await loadSprites(tester);
    await advance(tester, 1200);
    expect(find.text('12 / 12'), findsOneWidget);
    await shot(tester, 'b1-inicio');

    await advance(tester, 1200);
    expect(find.text('4,6 / 12'), findsOneWidget);
    await shot(tester, 'b2-critico');

    await advance(tester, 2350);
    expect(find.text('0 / 12'), findsOneWidget);
    expect(find.text('DERROTADO!'), findsOneWidget);
    expect(find.textContaining('COMBO x2'), findsOneWidget);
    await shot(tester, 'b3-golpe-final');

    await advance(tester, 600);
    await shot(tester, 'b4-queda');

    await advance(tester, 2500);
    await tester.pumpAndSettle();
    expect(find.text('VITÓRIA!'), findsOneWidget);
  });

  testWidgets('encerrar antes de vencer', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(battlePage(_Rolls([0.9])));
    await advance(tester, 3000);
    await tester.tap(find.text('Encerrar treino'));
    await tester.pumpAndSettle();
    expect(find.text('A LUTA CONTINUA'), findsOneWidget);
    expect(find.textContaining('escapou com 8,3 de vida'), findsOneWidget);
  });

  testWidgets('luta com o celular deitado', (tester) async {
    await setScreen(tester, portrait.flipped);
    await tester.pumpWidget(battlePage(_Rolls([0.9]), aspectRatio: 3 / 2));
    await loadSprites(tester);
    await advance(tester, 2450);
    await shot(tester, 'b5-deitado');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('fogo cresce com boa amplitude', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: WorkoutPage(source: SimulatedPoseSource()),
      ),
    );
    await advance(tester, 3600);
    expect(
      find.textContaining('Desça mais para acender o fogo'),
      findsOneWidget,
    );
    await shot(tester, '3a-frio');
    await advance(tester, 2400);
    expect(find.textContaining('BOA AMPLITUDE'), findsOneWidget);
    await shot(tester, '3b-boa-amplitude');
    await advance(tester, 4800);
    expect(find.textContaining('EM CHAMAS!'), findsOneWidget);
    await shot(tester, '3c-em-chamas');
    await advance(tester, 7200);
    expect(find.textContaining('FÚRIA!'), findsOneWidget);
    await shot(tester, '3d-furia');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('quadros da animação da luta', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(battlePage(_Rolls([0, 0.9])));
    await loadSprites(tester);
    for (var i = 0; i < 72; i++) {
      await advance(tester, 100);
      await shot(tester, 'quadros/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }, skip: _outputDir.isEmpty);

  testWidgets('treino com o celular deitado', (tester) async {
    await setScreen(tester, portrait.flipped);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: WorkoutPage(source: SimulatedPoseSource(aspectRatio: 3 / 2)),
      ),
    );
    await advance(tester, 10900);
    expect(find.text('4'), findsOneWidget);
    await shot(tester, '5-treino-deitado');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('permissão negada explica e permite tentar de novo', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    final source = _FailingSource(PoseSourceError.permissionDenied);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: WorkoutPage(source: source),
      ),
    );
    await tester.pump();
    expect(find.text('Sem acesso à câmera'), findsOneWidget);
    await shot(tester, '6-sem-permissao');

    source.error = null;
    await tester.tap(find.text('TENTAR DE NOVO'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Sem acesso à câmera'), findsNothing);
    expect(find.text('Apareça inteiro, de lado'), findsOneWidget);
  });

  testWidgets('sair do app libera a câmera', (tester) async {
    await setScreen(tester, portrait);
    final source = _FailingSource(null);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: WorkoutPage(source: source),
      ),
    );
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(source.stops, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(source.stops, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  });
}
