import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/duel/presentation/pages/duel_lobby_page.dart';
import 'package:pump_arena/features/duel/presentation/pages/duel_result_page.dart';
import 'package:pump_arena/features/duel/presentation/pages/duel_search_page.dart';
import 'package:pump_arena/features/duel/presentation/widgets/mode_card.dart';
import 'package:pump_arena/features/duel/presentation/widgets/versus_view.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/ranked/domain/breath.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';
import 'package:pump_arena/features/ranked/presentation/pages/ranked_path_page.dart';

/// Para salvar as telas em imagem:
/// flutter test --dart-define=SCREENSHOTS=/pasta test/screens
const _outputDir = String.fromEnvironment('SCREENSHOTS');

const _me = DuelCard(
  name: 'Luiz',
  avatar: Avatar(hair: HairStyle.undercut, beard: Beard.goatee),
  hunterClass: HunterClass.barbarian,
);
const _rival = DuelCard(
  name: 'Marina Duarte',
  avatar: Avatar(
    body: BodyType.female,
    hair: HairStyle.long,
    hairColor: 7,
    outfit: Outfit.armor,
  ),
  hunterClass: HunterClass.monk,
);

Duel _duel({
  Exercise exercise = Exercise.pushUp,
  bool training = false,
  Duration startsIn = const Duration(seconds: 6),
}) => Duel(
  id: 'd1',
  exercise: exercise,
  me: const DuelPlayer(_me),
  rival: const DuelPlayer(_rival),
  startsAt: DateTime.now().add(startsIn),
  training: training,
);

/// Gateway que faz só o que o teste mandar.
class _Gateway implements DuelGateway {
  _Gateway({this.training = false, this.recordError});

  @override
  final bool training;
  DuelError? recordError;
  DuelRecord result = const DuelRecord(
    modes: {Exercise.sitUp: Ranked(runes: 655, wins: 12, losses: 8, draws: 1)},
  );

  /// Se houver, o histórico só chega depois dele.
  Completer<void>? recordGate;
  int records = 0;
  int leaves = 0;
  final searches = <Exercise>[];
  Completer<Duel?>? pending;

  @override
  Future<DuelRecord> record() async {
    records++;
    await recordGate?.future;
    if (recordError case final error?) throw DuelFailure(error);
    return result;
  }

  @override
  Future<Duel?> find(Exercise exercise, DuelCard card) {
    searches.add(exercise);
    return (pending = Completer()).future;
  }

  @override
  Future<void> leave() async {
    leaves++;
    if (!(pending?.isCompleted ?? true)) pending!.complete();
  }

  @override
  Future<DuelScore> report(Duel duel, int reps) => throw UnimplementedError();
  @override
  Future<DuelResult> finish(Duel duel, int reps) => throw UnimplementedError();
}

const _sizes = {
  'normal': (Size(411, 891), 1.0),
  'pequena': (Size(360, 640), 1.3),
  'deitada': (Size(891, 411), 1.0),
};

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // O ambiente de teste não carrega a fonte de ícones sozinho.
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<void> setScreen(
    WidgetTester tester, [
    String name = 'normal',
    bool still = false,
  ]) async {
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

  Future<void> tapSeen(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await advance(tester, 400);
    await tester.tap(target);
    await advance(tester, 500);
  }

  Widget app(Widget home) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    home: home,
  );

  /// Abre o lobby e devolve os duelos entregues.
  Future<List<(DuelGateway, Duel)>> openLobby(
    WidgetTester tester, {
    DuelGateway? online,
    DuelGateway? training,
    VoidCallback? onSignIn,
  }) async {
    final matches = <(DuelGateway, Duel)>[];
    await tester.pumpWidget(app(const Scaffold()));
    // Por cima de outra tela, como no app: com o botão de voltar.
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => DuelLobbyPage(
                online: online,
                training: training ?? _Gateway(training: true),
                exercise: Exercise.sitUp,
                card: _me,
                onSignIn: onSignIn,
                onMatch: (context, gateway, duel) {
                  matches.add((gateway, duel));
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(body: Text('no duelo')),
                    ),
                  );
                },
              ),
            ),
          ),
    );
    await advance(tester, 600);
    return matches;
  }

  final searchButton = find.text('PROCURAR RIVAL');
  final trainButton = find.text('Treinar com rival simulado');

  testWidgets('sem servidor, avisa e o treino vira a ação principal', (
    tester,
  ) async {
    await setScreen(tester);
    final training = _Gateway(training: true);
    await openLobby(tester, training: training);
    expect(find.text('Duelo online ainda não disponível'), findsOneWidget);
    expect(searchButton, findsNothing);
    expect(trainButton, findsNothing);
    await shot(tester, 'd01-sem-servidor');
    await tester.tap(find.text('TREINAR COM RIVAL SIMULADO'));
    await advance(tester, 500);
    expect(training.searches, hasLength(1));
    expect(find.text('PREPARANDO RIVAL'), findsOneWidget);
    await advance(tester, 31000);
    expect(find.textContaining('Ninguém apareceu'), findsNothing);
  });

  testWidgets('sem conta, explica e oferece entrar', (tester) async {
    await setScreen(tester);
    final online = _Gateway(recordError: DuelError.signedOut);
    var signIns = 0;
    await openLobby(tester, online: online, onSignIn: () => signIns++);
    expect(find.text(DuelError.signedOut.message), findsOneWidget);
    expect(searchButton, findsNothing);
    expect(trainButton, findsOneWidget);
    await shot(tester, 'd02-sem-conta');
    await tester.tap(find.text('ENTRAR NA CONTA'));
    expect(signIns, 1);

    // Ao voltar do login, o lobby já se atualiza sozinho.
    online.recordError = null;
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('login')),
            ),
          ),
    );
    await advance(tester, 500);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await advance(tester, 500);
    expect(searchButton, findsOneWidget);
    expect(find.text('655'), findsOneWidget);
  });

  testWidgets('enquanto as runas carregam, já dá para buscar', (tester) async {
    await setScreen(tester);
    final online = _Gateway()..recordGate = Completer();
    await openLobby(tester, online: online);
    expect(find.text('...'), findsNWidgets(4));
    expect(searchButton, findsOneWidget);
    online.recordGate!.complete();
    await advance(tester, 100);
    expect(find.text('...'), findsNothing);
    expect(find.text('655'), findsOneWidget);
  });

  testWidgets('runas sem internet: avisa, tenta de novo e deixa buscar', (
    tester,
  ) async {
    await setScreen(tester);
    final online = _Gateway(recordError: DuelError.offline);
    await openLobby(tester, online: online);
    expect(find.text(DuelError.offline.message), findsOneWidget);
    expect(searchButton, findsOneWidget);
    await shot(tester, 'd03-runas-falharam');
    online.recordError = null;
    await tester.tap(find.text('Tentar de novo'));
    await advance(tester, 100);
    expect(find.text('vitórias'), findsOneWidget);
    expect(find.text('empate'), findsOneWidget);
  });

  testWidgets('sem fôlego, sobra o treino', (tester) async {
    await setScreen(tester);
    final online = _Gateway()
      ..result = DuelRecord(
        breath: Breath(DateTime.now().add(const Duration(minutes: 70))),
      );
    await openLobby(tester, online: online);
    expect(find.textContaining('Sem fôlego: volta em '), findsOneWidget);
    expect(searchButton, findsNothing);
    expect(find.text('TREINAR COM RIVAL SIMULADO'), findsOneWidget);
    await shot(tester, 'd06-sem-folego');
  });

  testWidgets('busca no modo escolhido e cancela', (tester) async {
    await setScreen(tester);
    final online = _Gateway();
    final matches = await openLobby(tester, online: online);
    // O modo já veio escolhido.
    expect(find.byType(ModeCard), findsNothing);
    expect(find.text('ABDOMINAL'), findsOneWidget);
    await shot(tester, 'd04-lobby');

    await tester.tap(searchButton);
    await advance(tester, 12500);
    expect(online.searches, [Exercise.sitUp]);
    expect(find.textContaining('ABDOMINAL'), findsOneWidget);
    expect(find.text('0:12'), findsOneWidget);
    await shot(tester, 'd05-busca');

    await tester.tap(find.text('CANCELAR'));
    await advance(tester, 600);
    expect(find.byType(DuelSearchPage), findsNothing);
    expect(online.leaves, 1);
    expect(matches, isEmpty);

    // O botão de voltar do sistema também sai da fila.
    await tester.tap(searchButton);
    await advance(tester, 600);
    await tester.binding.handlePopRoute();
    await advance(tester, 600);
    expect(find.byType(DuelSearchPage), findsNothing);
    expect(online.leaves, 2);
  });

  testWidgets('tela descartada no meio da busca sai da fila uma vez', (
    tester,
  ) async {
    await setScreen(tester);
    final online = _Gateway();
    await openLobby(tester, online: online);
    await tester.tap(searchButton);
    await advance(tester, 600);
    final search = online.pending!;
    await tester.pumpWidget(const SizedBox());
    expect(online.leaves, 1);
    expect(search.isCompleted, isTrue);
    await advance(tester, 3000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demora sugere treino sem parar a busca', (tester) async {
    await setScreen(tester);
    final online = _Gateway();
    final training = _Gateway(training: true);
    final matches = await openLobby(tester, online: online, training: training);
    await tester.tap(searchButton);
    await advance(tester, 29000);
    expect(find.textContaining('Ninguém apareceu'), findsNothing);
    await advance(tester, 2500);
    expect(find.textContaining('Ninguém apareceu'), findsOneWidget);
    expect(online.leaves, 0);
    await shot(tester, 'd06-demora');

    await tester.tap(find.text('Treinar com rival simulado').last);
    await advance(tester, 100);
    expect(online.leaves, 1);
    expect(training.searches, [Exercise.sitUp]);
    training.pending!.complete(_duel(training: true));
    await advance(tester, 2500);
    expect(matches.single.$1, training);
    expect(training.leaves, 0);
  });

  testWidgets('erro na busca mostra o motivo e tenta de novo', (tester) async {
    await setScreen(tester);
    final online = _Gateway();
    await openLobby(tester, online: online);
    await tester.tap(searchButton);
    await advance(tester, 600);
    online.pending!.completeError(const DuelFailure(DuelError.offline));
    await advance(tester, 100);
    expect(find.text(DuelError.offline.message), findsOneWidget);
    await shot(tester, 'd07-erro');
    await tester.tap(find.text('TENTAR DE NOVO'));
    await advance(tester, 100);
    expect(online.searches, hasLength(2));
    expect(find.text('PROCURANDO RIVAL'), findsOneWidget);

    // Conta vencida: tentar de novo não resolve, voltar sim.
    online.pending!.completeError(const DuelFailure(DuelError.signedOut));
    await advance(tester, 100);
    expect(find.text('TENTAR DE NOVO'), findsNothing);
    await tester.tap(find.text('VOLTAR'));
    await advance(tester, 600);
    expect(find.byType(DuelSearchPage), findsNothing);
    expect(online.leaves, 0);
  });

  testWidgets('rival achado: mostra os dois e entrega uma vez', (tester) async {
    await setScreen(tester);
    final online = _Gateway();
    final matches = await openLobby(tester, online: online);
    final before = online.records;
    await tester.tap(searchButton);
    await advance(tester, 600);
    online.pending!.complete(_duel());
    await advance(tester, 300);
    await shot(tester, 'd08-versus-entrando');
    await advance(tester, 700);
    expect(find.text('MARINA DUARTE'), findsOneWidget);
    expect(find.text('VS'), findsOneWidget);
    expect(matches, isEmpty);
    // Com o duelo combinado, voltar não desfaz.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(VersusView), findsOneWidget);
    await shot(tester, 'd09-versus');
    await advance(tester, 1000);
    expect(matches, hasLength(1));
    expect(matches.single.$1, online);
    await advance(tester, 3000);
    expect(find.text('no duelo'), findsOneWidget);
    expect(matches, hasLength(1));
    expect(online.leaves, 0);

    // De volta ao lobby, as runas são lidas de novo.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await advance(tester, 600);
    expect(online.records, before + 1);
  });

  testWidgets('com o início próximo, entrega sem esperar', (tester) async {
    await setScreen(tester);
    final online = _Gateway();
    final matches = await openLobby(tester, online: online);
    await tester.tap(searchButton);
    await advance(tester, 600);
    online.pending!.complete(_duel(startsIn: const Duration(seconds: 2)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(matches, hasLength(1));
  });

  testWidgets('a tela fica ligada enquanto procura', (tester) async {
    await setScreen(tester);
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pump_arena/screen'),
      (call) async {
        calls.add(call.arguments);
        return null;
      },
    );
    final online = _Gateway();
    await openLobby(tester, online: online);
    expect(calls, isEmpty);
    await tester.tap(searchButton);
    await advance(tester, 600);
    expect(calls, [true]);
    // Busca parada: o celular volta a cuidar da tela.
    online.pending!.completeError(const DuelFailure(DuelError.offline));
    await advance(tester, 100);
    expect(calls, [true, false]);
    await tester.tap(find.text('TENTAR DE NOVO'));
    await advance(tester, 100);
    await tapSeen(tester, find.text('CANCELAR'));
    await advance(tester, 600);
    expect(calls, [true, false, true, false]);
  });

  group('resultado', () {
    Future<void> open(
      WidgetTester tester,
      DuelScore score,
      DuelOutcome outcome, {
      int change = 0,
      Breath breath = const Breath(),
      Stage? stage,
      bool training = false,
      bool settle = true,
      VoidCallback? onAgain,
      VoidCallback? onClose,
    }) async {
      await tester.pumpWidget(
        app(
          DuelResultPage(
            duel: _duel(training: training),
            result: DuelResult(
              score: score,
              outcome: outcome,
              change: change,
              stage: stage,
              ranked: training ? null : Ranked(runes: 655 + change),
              breath: training ? null : breath,
            ),
            onAgain: onAgain ?? () {},
            onClose: onClose ?? () {},
          ),
        ),
      );
      if (settle) await tester.pumpAndSettle();
    }

    testWidgets('girar o celular não refaz a contagem', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 27, rival: 22),
        DuelOutcome.win,
        change: 30,
      );
      expect(find.text('685'), findsOneWidget);
      for (final name in ['deitada', 'normal']) {
        tester.view.physicalSize = _sizes[name]!.$1 * 2;
        await tester.pump();
        expect(find.text('685'), findsOneWidget);
        expect(tester.hasRunningAnimations, isFalse);
      }
    });

    for (final (outcome, change) in [
      (DuelOutcome.win, 30),
      (DuelOutcome.loss, -20),
    ]) {
      testWidgets('as runas contam uma a uma: ${outcome.name}', (tester) async {
        await setScreen(tester);
        await open(
          tester,
          const DuelScore(mine: 27, rival: 22),
          outcome,
          change: change,
          settle: false,
        );
        int shown() => tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => int.tryParse(text.data ?? ''))
            .nonNulls
            .firstWhere((n) => n > 600);
        expect(shown(), 655);
        final seen = <int>{};
        for (var i = 0; i < 200; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          seen.add(shown());
          if (i == 70) await shot(tester, 'd15-runas-${outcome.name}');
        }
        // Passa por todos os números, sem pular.
        expect(seen, hasLength(change.abs() + 1));
        expect(seen.last, 655 + change);
        expect(tester.hasRunningAnimations, isFalse);
      });
    }

    testWidgets('vitória', (tester) async {
      await setScreen(tester);
      var again = 0, closed = 0;
      await open(
        tester,
        const DuelScore(mine: 27, rival: 22),
        DuelOutcome.win,
        change: 30,
        onAgain: () => again++,
        onClose: () => closed++,
      );
      expect(find.text('VITÓRIA'), findsOneWidget);
      expect(find.text('Você acendeu 30'), findsOneWidget);
      expect(find.text('685'), findsOneWidget);
      expect(find.textContaining('5\u00A0flexões a mais'), findsOneWidget);
      await shot(tester, 'd10-vitoria');
      await tester.tap(find.text('DUELAR DE NOVO'));
      await tester.tap(find.text('Sair'));
      expect((again, closed), (1, 1));
    });

    testWidgets('derrota', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 19, rival: 22),
        DuelOutcome.loss,
        change: -20,
      );
      expect(find.text('DERROTA'), findsOneWidget);
      expect(find.text('20 se apagaram'), findsOneWidget);
      expect(find.text('635'), findsOneWidget);
      expect(find.textContaining('número a bater'), findsOneWidget);
      await shot(tester, 'd11-derrota');
    });

    testWidgets('empate', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 20, rival: 20),
        DuelOutcome.draw,
      );
      expect(find.text('EMPATE'), findsOneWidget);
      expect(find.text('Empate não muda as runas'), findsOneWidget);
      expect(find.text('655'), findsOneWidget);
      await shot(tester, 'd12-empate');
    });

    testWidgets('etapa nova e fim do fôlego', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 27, rival: 22),
        DuelOutcome.win,
        change: 30,
        breath: Breath(DateTime.now().add(const Duration(minutes: 70))),
        stage: Ranked.stages[16],
      );
      expect(find.textContaining('Baú de etapa'), findsOneWidget);
      expect(find.text('DUELAR DE NOVO'), findsNothing);
      expect(find.text('TREINAR'), findsOneWidget);
      await shot(tester, 'd14-etapa');
    });

    testWidgets('andar novo: a torre aparece sozinha, uma vez', (tester) async {
      await setScreen(tester);
      Future<void> win() => open(
        tester,
        const DuelScore(mine: 27, rival: 22),
        DuelOutcome.win,
        change: 150,
        stage: Ranked.stages[19],
      );
      await win();
      expect(find.text('O andar 5 se abriu!'), findsOneWidget);
      expect(find.byType(RankedPathPage), findsNothing);
      await advance(tester, 1500);
      expect(find.byType(RankedPathPage), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Novo andar aberto'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('VITÓRIA'), findsOneWidget);
      await advance(tester, 3000);
      expect(find.byType(RankedPathPage), findsNothing);

      // Quem sai antes não é puxado para a torre.
      await tester.pumpWidget(const SizedBox());
      await win();
      await tester.pumpWidget(const SizedBox());
      await advance(tester, 3000);
    });

    testWidgets('treino não vale runas', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 20, rival: 12),
        DuelOutcome.win,
        training: true,
      );
      expect(find.text('Treino: não vale runas'), findsOneWidget);
      expect(find.textContaining('Runas de'), findsNothing);
      await shot(tester, 'd13-treino');
    });

    testWidgets('rival que saiu', (tester) async {
      await setScreen(tester);
      await open(
        tester,
        const DuelScore(mine: 3, rival: 5, rivalLeft: true),
        DuelOutcome.win,
        change: 30,
      );
      expect(find.textContaining('saiu antes do fim'), findsOneWidget);
    });
  });

  // Estouro de layout já derruba o teste sozinho.
  for (final name in ['normal', 'pequena', 'deitada']) {
    testWidgets('tudo cabe na tela $name', (tester) async {
      await setScreen(tester, name, true);
      final online = _Gateway();
      final matches = await openLobby(tester, online: online);
      await shot(tester, 't-$name-1-lobby');
      // Sem animações, a busca fica parada: só o relógio anda.
      await tester.tap(searchButton);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      await advance(tester, 31000);
      await shot(tester, 't-$name-2-busca');
      await tester.ensureVisible(find.text('CANCELAR'));
      online.pending!.completeError(const DuelFailure(DuelError.unknown));
      await advance(tester, 100);
      await shot(tester, 't-$name-3-erro');
      await tapSeen(tester, find.text('TENTAR DE NOVO'));
      online.pending!.complete(_duel());
      await tester.pump();
      await tester.pump();
      await shot(tester, 't-$name-4-versus');
      await advance(tester, 2500);
      expect(matches, hasLength(1));

      await tester.pumpWidget(const SizedBox());
      await openLobby(tester);
      await shot(tester, 't-$name-5-sem-servidor');
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(
        app(
          DuelResultPage(
            duel: _duel(),
            result: const DuelResult(
              score: DuelScore(mine: 19, rival: 22),
              outcome: DuelOutcome.loss,
              change: -20,
              ranked: Ranked(runes: 635),
            ),
            onAgain: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pump();
      expect(find.text('635'), findsOneWidget);
      await shot(tester, 't-$name-6-resultado');
    });
  }
}
