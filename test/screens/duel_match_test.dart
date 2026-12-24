import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/duel/presentation/pages/duel_match_page.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_source.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Para salvar as telas em imagem:
/// flutter test --update-goldens --dart-define=SCREENSHOTS=/pasta
/// test/screens/duel_match_test.dart
const _outputDir = String.fromEnvironment('SCREENSHOTS');

/// O rival simulado, com falhas quando o teste pede.
class _Gateway extends TrainingDuelGateway {
  _Gateway({required super.now}) : super(random: Random(5));

  DuelFailure? reportError;
  DuelFailure? finishError;
  bool rivalLeft = false;

  @override
  Future<DuelScore> report(Duel duel, int reps) async {
    if (reportError case final error?) throw error;
    final score = await super.report(duel, reps);
    return DuelScore(
      mine: score.mine,
      rival: score.rival,
      rivalLeft: rivalLeft,
    );
  }

  @override
  Future<DuelResult> finish(Duel duel, int reps) async {
    if (finishError case final error?) throw error;
    return super.finish(duel, reps);
  }
}

class _FailingSource implements PoseSource {
  PoseSourceError? error = PoseSourceError.permissionDenied;

  @override
  Stream<PoseFrame> get frames => const Stream.empty();
  @override
  Future<void> start() async {
    if (error case final e?) throw PoseSourceException(e);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // O ambiente de teste não carrega a fonte de ícones sozinho.
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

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
      for (final element in find.byType(ImageLayers).evaluate()) {
        final widget = element.widget as ImageLayers;
        final providers = ImageLayers.providers(
          element,
          widget.layers,
          widget.grid,
          (element.findRenderObject()! as RenderBox).size.width,
        );
        await Future.wait([
          for (final provider in providers) precacheImage(provider, element),
        ]);
      }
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

  Future<void> advance(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  const portrait = Size(411, 891);

  late _Gateway gateway;
  late Duel duel;
  final results = <DuelResult>[];

  /// Abre o duelo por cima de uma tela inicial.
  Future<void> open(
    WidgetTester tester, {
    bool training = true,
    bool record = true,
    Exercise exercise = Exercise.pushUp,
    Duration wait = const Duration(seconds: 5),
    PoseSource? source,
    double aspectRatio = 2 / 3,
    double textScale = 1,
    String name = 'Luiz',
    String rival = 'Camila',
  }) async {
    results.clear();
    final now = tester.binding.clock.now;
    gateway = _Gateway(now: now);
    duel = Duel(
      id: 'teste',
      exercise: exercise,
      me: DuelPlayer(
        card: DuelCard(
          name: name,
          avatar: const Avatar(
            beard: Beard.stubble,
            hair: HairStyle.undercut,
            outfit: Outfit.hoodie,
          ),
        ),
        rating: 1247,
      ),
      rival: DuelPlayer(
        card: DuelCard(
          name: rival,
          avatar: const Avatar(
            body: BodyType.female,
            hair: HairStyle.ponytail,
            hairColor: 5,
            skin: 1,
            outfit: Outfit.tank,
          ),
        ),
        rating: 1263,
      ),
      startsAt: now().add(wait),
      training: training,
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: Text('início')),
      ),
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            PageRouteBuilder<void>(
              transitionDuration: Duration.zero,
              pageBuilder: (_, _, _) => DuelMatchPage(
                gateway: gateway,
                duel: duel,
                source:
                    source ??
                    SimulatedPoseSource(
                      aspectRatio: aspectRatio,
                      exercise: () => exercise,
                    ),
                record: record,
                now: now,
                onResult: (context, result) {
                  results.add(result);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('resultado')),
                    ),
                  );
                },
              ),
            ),
          ),
    );
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  Future<int> savedReps() async {
    final workouts = (await ProgressStore().load()).workouts;
    return workouts.isEmpty ? 0 : workouts.single.total;
  }

  Color? clockColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  testWidgets('do "3, 2, 1" ao resultado, com o treino guardado', (
    tester,
  ) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.method);
        return null;
      },
    );
    await setScreen(tester, portrait);
    await open(tester, training: false);
    await advance(tester, 500);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('PREPARE-SE'), findsOneWidget);
    expect(find.text('DUELO'), findsOneWidget);
    await shot(tester, '01-espera');
    await advance(tester, 2000);
    expect(find.text('3'), findsOneWidget);
    await shot(tester, '02-tres');
    expect(haptics, isEmpty);
    await advance(tester, 2800);
    expect(find.text('PREPARE-SE'), findsNothing);
    expect(haptics, hasLength(1));
    await shot(tester, '03-vai');

    await advance(tester, 27700);
    expect(clockColor(tester, '0:32'), AppColors.text);
    await shot(tester, '04-partida');
    await advance(tester, 24000);
    expect(clockColor(tester, '0:08'), AppColors.danger);
    await shot(tester, '05-fim-proximo');

    await advance(tester, 8300);
    expect(find.text('TEMPO!'), findsOneWidget);
    expect(haptics, hasLength(2));
    expect(results, isEmpty);
    await shot(tester, '06-tempo');
    await advance(tester, 2000);
    expect(find.text('resultado'), findsOneWidget);
    expect(results.single.score.mine, inInclusiveRange(23, 26));
    expect(await savedReps(), results.single.score.mine);
    await close(tester);
    expect(await savedReps(), results.single.score.mine);
  });

  testWidgets('demonstração não guarda treino', (tester) async {
    await setScreen(tester, portrait);
    await open(tester, record: false, wait: Duration.zero);
    await advance(tester, 63000);
    expect(results.single.score.mine, greaterThan(20));
    expect(await savedReps(), 0);
    await close(tester);
  });

  testWidgets('sair pede confirmação e guarda o que foi feito', (tester) async {
    await setScreen(tester, portrait);
    await open(tester, training: false, wait: Duration.zero);
    await advance(tester, 8000);
    await tester.tap(find.text('SAIR'));
    await advance(tester, 400);
    expect(find.textContaining('Vale só o que você já fez'), findsOneWidget);
    await shot(tester, '07-sair');
    await tester.tap(find.text('Ficar'));
    await advance(tester, 400);
    expect(find.text('DUELO'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await advance(tester, 400);
    await tester.tap(find.text('Sair'));
    await advance(tester, 400);
    expect(find.text('início'), findsOneWidget);
    expect(find.text('DUELO'), findsNothing);
    expect(results, isEmpty);
    expect(await savedReps(), greaterThan(1));
    await close(tester);
  });

  testWidgets('no treino, sair não é derrota', (tester) async {
    await setScreen(tester, portrait);
    await open(tester);
    expect(find.text('TREINO'), findsOneWidget);
    // Vale já na contagem inicial.
    await tester.tap(find.text('SAIR'));
    await advance(tester, 400);
    expect(find.textContaining('derrota'), findsNothing);
    expect(find.textContaining('não perde pontos'), findsOneWidget);
    await close(tester);
  });

  testWidgets('o tempo acaba com a pergunta de saída aberta', (tester) async {
    await setScreen(tester, portrait);
    await open(tester, wait: Duration.zero);
    await advance(tester, 58000);
    await tester.tap(find.text('SAIR'));
    await advance(tester, 6000);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('resultado'), findsOneWidget);
    expect(results, hasLength(1));
    await close(tester);
  });

  testWidgets('sem conexão avisa; rival que sai também', (tester) async {
    await setScreen(tester, portrait);
    await open(tester, training: false, wait: Duration.zero);
    await advance(tester, 6000);
    gateway.reportError = const DuelFailure(DuelError.offline);
    await advance(tester, 1000);
    expect(find.textContaining('SEM CONEXÃO'), findsOneWidget);
    await shot(tester, '08-sem-conexao');
    gateway
      ..reportError = null
      ..rivalLeft = true;
    await advance(tester, 1000);
    expect(find.textContaining('SEM CONEXÃO'), findsNothing);
    expect(find.textContaining('O RIVAL SAIU'), findsOneWidget);
    await shot(tester, '09-rival-saiu');

    gateway.finishError = const DuelFailure(DuelError.offline);
    await advance(tester, 54000);
    expect(find.text(DuelError.offline.message), findsOneWidget);
    // As repetições já estão guardadas, mesmo sem resultado.
    expect(await savedReps(), greaterThan(20));
    await shot(tester, '10-falha-no-fim');
    gateway.finishError = null;
    await tester.tap(find.text('ENVIAR DE NOVO'));
    await advance(tester, 500);
    expect(results, hasLength(1));
    await close(tester);
  });

  testWidgets('sem câmera explica, com o relógio à vista', (tester) async {
    await setScreen(tester, portrait);
    final source = _FailingSource();
    await open(tester, source: source);
    await advance(tester, 300);
    expect(find.text('Sem acesso à câmera'), findsOneWidget);
    expect(find.text('COMEÇA EM 5'), findsOneWidget);
    await shot(tester, '11-sem-camera');
    await advance(tester, 6000);
    expect(find.text('0:59'), findsOneWidget);
    source.error = null;
    await tester.tap(find.text('TENTAR DE NOVO'));
    await advance(tester, 200);
    expect(find.text('Sem acesso à câmera'), findsNothing);
    expect(find.text('Apareça inteiro na câmera'), findsOneWidget);
    await close(tester);
  });

  testWidgets('fora de posição, a espera diz o que fazer', (tester) async {
    for (final (name, size) in [
      ('em-pe', const Size(360, 640)),
      ('deitado', const Size(640, 360)),
    ]) {
      await setScreen(tester, size);
      await open(
        tester,
        exercise: Exercise.sitUp,
        source: _FailingSource()..error = null,
      );
      await advance(tester, 300);
      expect(find.text('DEITE DE COSTAS, JOELHOS DOBRADOS'), findsOneWidget);
      await shot(tester, '12-fora-de-posicao-$name');
      await close(tester);
    }
  });

  testWidgets('minimizar fecha a câmera, mas o tempo segue', (tester) async {
    await setScreen(tester, portrait);
    await open(tester, wait: Duration.zero);
    await advance(tester, 8000);
    void go(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    await tester.pump();
    final hidden = await savedReps();
    expect(hidden, greaterThan(0));
    await tester.pump(const Duration(seconds: 20));
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    await advance(tester, 6000);
    expect(find.text('0:26'), findsOneWidget);

    // Voltar só depois do fim cai direto no resultado.
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 90));
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    await advance(tester, 1000);
    expect(results, hasLength(1));
    expect(results.single.score.mine, greaterThan(hidden));
    expect(await savedReps(), results.single.score.mine);
    await close(tester);
  });

  for (final (name, size, scale) in [
    ('pequena', const Size(360, 640), 1.0),
    ('pequena-letra-grande', const Size(360, 640), 1.3),
    ('letra-grande', portrait, 1.3),
    ('deitada', const Size(891, 411), 1.0),
    ('deitada-pequena', const Size(640, 360), 1.3),
  ]) {
    testWidgets('cabe em tela $name', (tester) async {
      await setScreen(tester, size);
      await open(
        tester,
        exercise: name.startsWith('deitada') ? Exercise.squat : Exercise.sitUp,
        aspectRatio: size.width > size.height ? 3 / 2 : 2 / 3,
        textScale: scale,
        name: 'Maximiliano Albuquerque',
        rival: 'Wellington Nascimento',
      );
      await advance(tester, 1000);
      await shot(tester, 't-$name-1-espera');
      await advance(tester, 20000);
      gateway
        ..reportError = const DuelFailure(DuelError.offline)
        ..finishError = const DuelFailure(DuelError.offline);
      await advance(tester, 1000);
      expect(find.textContaining('SEM CONEXÃO'), findsOneWidget);
      await shot(tester, 't-$name-2-partida');
      await tester.tap(find.text('SAIR'));
      await advance(tester, 400);
      await tester.tap(find.text('Ficar'));
      await advance(tester, 45000);
      await shot(tester, 't-$name-3-fim');
      expect(find.text('ENVIAR DE NOVO'), findsOneWidget);
      await close(tester);

      await open(tester, source: _FailingSource(), textScale: scale);
      await advance(tester, 300);
      await shot(tester, 't-$name-4-sem-camera');
      await close(tester);
    });
  }

  testWidgets('quadros da partida', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await open(tester, wait: const Duration(seconds: 2));
    // Os primeiros segundos já passaram: o placar aparece em andamento.
    await advance(tester, 22000);
    for (var i = 0; i < 100; i++) {
      await advance(tester, 100);
      await shot(tester, 'partida/${'$i'.padLeft(3, '0')}');
    }
    await close(tester);
  }, skip: _outputDir.isEmpty);
}
