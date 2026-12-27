import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/duel/presentation/pages/duel_match_page.dart';
import 'package:pump_arena/features/friends/domain/friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/friend_hall.dart';
import 'package:pump_arena/features/friends/domain/friends.dart';
import 'package:pump_arena/features/friends/presentation/friends_flow.dart';
import 'package:pump_arena/features/friends/presentation/pages/friends_page.dart';
import 'package:pump_arena/features/friends/presentation/pages/room_page.dart';
import 'package:pump_arena/features/friends/presentation/pages/room_result_page.dart';
import 'package:pump_arena/features/friends/presentation/widgets/friend_parts.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_accounts.dart';
import '../fake_friends.dart';

/// Para salvar as telas em imagem:
/// flutter test --update-goldens --dart-define=SCREENSHOTS=/pasta
/// test/screens/friends_test.dart
const _outputDir = String.fromEnvironment('SCREENSHOTS');

class _NoReminders implements ReminderScheduler {
  @override
  Future<bool> allow() async => false;
  @override
  Future<bool> allowed() async => false;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Faz o papel da casca do app: pergunta enquanto está na tela.
class _Awake extends StatefulWidget {
  const _Awake(this.hall, {required this.child});

  final FriendHall hall;
  final Widget child;

  @override
  State<_Awake> createState() => _AwakeState();
}

class _AwakeState extends State<_Awake> {
  @override
  void initState() {
    super.initState();
    widget.hall.wake();
  }

  @override
  void dispose() {
    widget.hall.sleep();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  late FakeFriends server;
  late FriendHall hall;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    server = FakeFriends();
    hall = FriendHall(server);
  });
  tearDown(() => hall.dispose());

  void setScreen(WidgetTester tester, [Size size = const Size(411, 891)]) {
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
        for (final provider in ImageLayers.providers(
          element,
          widget.layers,
          widget.grid,
          (element.findRenderObject()! as RenderBox).size.width,
        )) {
          await precacheImage(provider, element);
        }
      }
      await GoogleFonts.pendingFonts();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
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

  /// Abre a lista por cima de uma tela inicial, como no app.
  Future<FriendsFlow> openList(
    WidgetTester tester, {
    Size size = const Size(411, 891),
    double scale = 1,
    VoidCallback? onSignIn,
  }) async {
    setScreen(tester, size);
    final flow = FriendsFlow(
      hall: hall,
      card: myCard,
      onSignIn: onSignIn,
      openSource: (exercise) => SimulatedPoseSource(exercise: () => exercise),
      now: tester.binding.clock.now,
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: _Awake(
          hall,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    flow.openList(context, exercise: Exercise.pushUp),
                child: const Text('início'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('início'));
    await advance(tester, 600);
    return flow;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await advance(tester, 600);
  }

  /// Entra na sala que o servidor já tem.
  Future<void> openRoom(
    WidgetTester tester,
    Room current, {
    Size size = const Size(411, 891),
    double scale = 1,
  }) async {
    final flow = await openList(tester, size: size, scale: scale);
    server.current = current;
    unawaited(
      flow.enter(
        tester.element(find.byType(FriendsPage)),
        () => server.joinCode('W4TR9K', myCard),
      ),
    );
    await advance(tester, 600);
    expect(find.byType(RoomPage), findsOneWidget);
  }

  group('lista', () {
    testWidgets('mostra o código, os pedidos e quem está por perto', (t) async {
      await openList(t);
      expect(find.text('#K7PX4M'), findsOneWidget);
      expect(find.text('4 AMIGOS'), findsOneWidget);
      // Só quem está livre e no app pode ser chamado.
      expect(find.text('Chamar'), findsNWidgets(2));
      expect(find.text('Em uma partida'), findsOneWidget);
      await shot(t, 'amigos');
      await tap(t, find.bySemanticsLabel('Aceitar Larissa'));
      expect(server.calls, contains('answer larissa true'));
    });

    testWidgets('adiciona pelo código e limpa o campo', (t) async {
      await openList(t);
      await t.enterText(find.byType(TextField), '#w4-tr9kxx');
      expect(find.text('W4TR9K'), findsOneWidget);
      await tap(t, find.text('Adicionar'));
      expect(server.calls, contains('add W4TR9K'));
      expect(find.text('Pedido enviado'), findsOneWidget);
      expect(find.text('W4TR9K'), findsNothing);
    });

    testWidgets('código errado avisa e continua escrito', (t) async {
      server.errors['add'] = FriendError.notFound;
      await openList(t);
      await t.enterText(find.byType(TextField), 'ABCDEF');
      await tap(t, find.text('Adicionar'));
      expect(find.text(FriendError.notFound.message), findsOneWidget);
      expect(find.text('ABCDEF'), findsOneWidget);
    });

    testWidgets('desfazer e bloquear perguntam antes', (t) async {
      await openList(t);
      await tap(t, find.text('Camila'));
      await tap(t, find.text('Desfazer amizade'));
      expect(server.count('remove'), 0);
      await tap(t, find.text('Desfazer'));
      expect(server.calls, contains('remove camila false'));
      await tap(t, find.text('Diego'));
      await tap(t, find.text('Bloquear'));
      await tap(t, find.text('Bloquear'));
      expect(server.calls, contains('remove diego true'));
    });

    testWidgets('chamar abre a sala e manda o convite', (t) async {
      await openList(t);
      await tap(t, find.text('Chamar').first);
      await tap(t, find.text('2 x 2'));
      expect(
        server.calls,
        containsAllInOrder(['open 4 pushUp', 'invite camila']),
      );
      expect(find.byType(RoomPage), findsOneWidget);
    });

    testWidgets('entra pelo código da sala', (t) async {
      await openList(t);
      server.current = roomOf([camila, myCard], me: 1);
      await tap(t, find.text('Tenho o código de uma sala'));
      await t.enterText(find.byType(TextField).last, 'w4tr9k');
      await tap(t, find.text('Entrar'));
      expect(server.calls, contains('joinCode W4TR9K'));
      expect(find.byType(RoomPage), findsOneWidget);
    });

    testWidgets('sem conta, leva a entrar', (t) async {
      server.error = FriendError.signedOut;
      var asked = 0;
      await openList(t, onSignIn: () => asked++);
      expect(find.text('1 X 1'), findsNothing);
      await tap(t, find.text('Entrar na conta'));
      expect(asked, 1);
    });

    testWidgets('sem internet, tenta de novo', (t) async {
      server.error = FriendError.offline;
      await openList(t);
      expect(find.text(FriendError.offline.message), findsOneWidget);
      server.error = null;
      await tap(t, find.text('Tentar de novo'));
      expect(find.text('#K7PX4M'), findsOneWidget);
    });

    testWidgets('lista vazia explica o que fazer', (t) async {
      server.list = const Friends(code: 'K7PX4M');
      await openList(t);
      expect(find.textContaining('Copie seu código'), findsOneWidget);
      await shot(t, 'amigos_vazio');
    });
  });

  group('sala', () {
    testWidgets('lugar vazio chama amigo, copia e muda de lado', (t) async {
      await openRoom(t, roomOf([myCard, diego, camila, null], ready: {0, 1}));
      expect(find.text('Começa quando todos confirmarem'), findsNothing);
      expect(find.text('Faltam 1 lugar e 1 confirmar'), findsOneWidget);
      await shot(t, 'sala_2x2');
      await tap(t, find.text('Chamar'));
      await shot(t, 'sala_chamar');
      await tap(t, find.text('Chamar').last);
      expect(server.calls, contains('invite marina'));
      await tap(t, find.text('Mudar para este lugar'));
      expect(server.calls, contains('move 3'));
    });

    testWidgets('completa com desconhecidos, e a partida abre', (t) async {
      // Já jogou nesta sala; a outra ainda está na primeira partida.
      await openRoom(t, roomOf([myCard, camila, null, null], round: 3));
      await shot(t, 'sala_completar');
      await tap(t, find.text('COMPLETAR'));
      expect(server.calls, contains('seek true'));
      server.current = roomOf(
        [myCard, null, camila, null],
        round: 3,
        seeking: true,
      );
      await advance(t, 2500);
      expect(find.text('Toque para parar'), findsOneWidget);
      expect(find.text('PRONTO'), findsNothing);
      await shot(t, 'sala_procurando');
      await tap(t, find.text('PROCURANDO'));
      expect(server.calls, contains('seek false'));
      server
        ..score = ((reps) => RoomScore(reps: [reps, 12, 4, 33]))
        ..current = roomOf(
          [rafael, myCard, diego, camila],
          id: 'outra',
          me: 1,
          round: 1,
          startsAt: t.binding.clock.now().add(const Duration(seconds: 9)),
        );
      await advance(t, 2500);
      expect(find.byType(DuelMatchPage), findsOneWidget);
      await t.binding.handlePopRoute();
      await advance(t, 600);
    });

    testWidgets('só quem comanda procura', (t) async {
      await openRoom(t, roomOf([camila, null, myCard, null], me: 2));
      expect(find.text('COMPLETAR'), findsNothing);
      server.current = roomOf(
        [camila, null, myCard, null],
        me: 2,
        seeking: true,
      );
      await advance(t, 2500);
      expect(find.text('Faltam 2 pessoas'), findsOneWidget);
      await tap(t, find.text('PROCURANDO'));
      expect(server.count('seek'), 0);
    });

    testWidgets('confirma e volta atrás', (t) async {
      await openRoom(t, roomOf([myCard, camila], ready: {1}));
      await shot(t, 'sala_1x1');
      expect(find.text('COMPLETAR'), findsNothing);
      await tap(t, find.text('PRONTO'));
      expect(server.calls, contains('ready true'));
      server.current = roomOf([myCard, camila], ready: {0});
      await advance(t, 2500);
      expect(find.text('Falta 1 confirmar'), findsOneWidget);
      await tap(t, find.text('ESPERANDO'));
      expect(server.calls, contains('ready false'));
    });

    testWidgets('quem comanda troca o exercício e tira gente', (t) async {
      await openRoom(t, roomOf([myCard, camila]));
      await tap(t, find.textContaining('60 segundos'));
      await tap(t, find.textContaining('AGACHAMENTO').first);
      expect(server.calls, contains('change squat null'));
      await tap(t, find.text('CAMILA'));
      await tap(t, find.text('Tirar'));
      expect(server.calls, contains('change null 1'));
    });

    testWidgets('quem não comanda só olha', (t) async {
      await openRoom(t, roomOf([camila, myCard], me: 1));
      await tap(t, find.textContaining('60 segundos'));
      await tap(t, find.text('CAMILA'));
      expect(server.count('change'), 0);
      expect(find.byType(RoomPage), findsOneWidget);
    });

    testWidgets('quem foi tirado volta à lista com o motivo', (t) async {
      await openRoom(t, roomOf([camila, myCard], me: 1));
      server.current = null;
      await advance(t, 3000);
      expect(find.byType(RoomPage), findsNothing);
      expect(find.byType(FriendsPage), findsOneWidget);
      expect(find.text('Você não está mais na sala.'), findsOneWidget);
    });

    testWidgets('sem conexão avisa, e a sala continua', (t) async {
      await openRoom(t, roomOf([myCard, camila]));
      server.error = FriendError.offline;
      await advance(t, 2500);
      expect(find.text('Sem conexão. Tentando de novo...'), findsOneWidget);
      server.error = null;
      await advance(t, 2500);
      expect(find.text('Sem conexão. Tentando de novo...'), findsNothing);
    });

    testWidgets('sair com gente pergunta antes', (t) async {
      await openRoom(t, roomOf([myCard, camila]));
      await t.binding.handlePopRoute();
      await advance(t, 600);
      await tap(t, find.text('Voltar'));
      expect(find.byType(RoomPage), findsOneWidget);
      await t.binding.handlePopRoute();
      await advance(t, 600);
      await tap(t, find.text('Sair'));
      expect(find.byType(RoomPage), findsNothing);
      expect(server.count('leave'), 1);
    });
  });

  group('partida', () {
    testWidgets('2 x 2 do início ao fim, e revanche', (t) async {
      await openRoom(t, roomOf([myCard, diego, camila, rafael]));
      server
        ..score = ((reps) => RoomScore(
          reps: [reps, 5, 4, 3],
          left: const [false, false, false, true],
        ))
        ..current = roomOf(
          [myCard, diego, camila, rafael],
          round: 1,
          startsAt: t.binding.clock.now().add(const Duration(seconds: 10)),
        );
      // Uma folha aberta não pode ficar na frente da partida.
      await tap(t, find.textContaining('60 segundos'));
      await advance(t, 2600);
      expect(find.byType(DuelMatchPage), findsOneWidget);
      await advance(t, 30000);
      expect(find.text('2 CONTRA 2'), findsOneWidget);
      expect(find.text('Saiu'), findsOneWidget);
      expect(server.count('report'), greaterThan(5));
      await shot(t, 'partida_2x2');
      server.current = roomOf([myCard, diego, camila, rafael], round: 1);
      await advance(t, 45000);
      expect(find.byType(RoomResultPage), findsOneWidget);
      expect(find.text('VITÓRIA'), findsOneWidget);
      expect(find.textContaining('Sua dupla venceu por'), findsOneWidget);
      await shot(t, 'resultado_2x2');
      // A demonstração não conta como treino.
      expect((await ProgressStore().load()).workouts, isEmpty);

      await tap(t, find.text('REVANCHE'));
      expect(find.byType(RoomPage), findsOneWidget);
      expect(server.calls, contains('ready true'));
      expect(server.count('leave'), 0);
      // A mesma partida não abre de novo.
      await advance(t, 5000);
      expect(find.byType(DuelMatchPage), findsNothing);
    });

    testWidgets('1 x 1: sair do resultado deixa a sala', (t) async {
      server.score = (reps) => RoomScore(reps: [50, reps]);
      await openRoom(t, roomOf([camila, myCard], me: 1));
      server.current = roomOf(
        [camila, myCard],
        me: 1,
        round: 1,
        startsAt: t.binding.clock.now().add(const Duration(seconds: 10)),
      );
      await advance(t, 77000);
      expect(find.text('DERROTA'), findsOneWidget);
      expect(find.textContaining('Camila venceu por'), findsOneWidget);
      await shot(t, 'resultado_1x1');
      await tap(t, find.text('SAIR'));
      expect(find.byType(FriendsPage), findsOneWidget);
      expect(server.count('leave'), 1);
    });

    testWidgets('sair no meio também sai da sala', (t) async {
      server.score = (reps) => RoomScore(reps: [reps, 5]);
      await openRoom(t, roomOf([myCard, camila]));
      server.current = roomOf(
        [myCard, camila],
        round: 1,
        startsAt: t.binding.clock.now().add(const Duration(seconds: 4)),
      );
      await advance(t, 12000);
      await t.binding.handlePopRoute();
      await advance(t, 600);
      expect(find.text('Sair da partida?'), findsOneWidget);
      await tap(t, find.text('Sair'));
      expect(find.byType(FriendsPage), findsOneWidget);
      expect(server.count('leave'), 1);
    });
  });

  group('cabe em qualquer tela', () {
    const screens = [
      (Size(360, 640), 2.0),
      (Size(320, 568), 1.3),
      (Size(891, 411), 1.3),
      (Size(640, 360), 1.0),
      (Size(820, 1180), 1.0),
    ];
    for (final (size, scale) in screens) {
      testWidgets('$size letra $scale', (t) async {
        final name = '${size.width.toInt()}x${size.height.toInt()}';
        await openRoom(
          t,
          roomOf([myCard, null, camila, rafael], away: {3}),
          size: size,
          scale: scale,
        );
        await shot(t, 'cabe_sala_$name');
        server
          ..score = ((reps) => RoomScore(reps: [reps, 12, 4, 33]))
          ..current = roomOf(
            [myCard, diego, camila, rafael],
            round: 1,
            startsAt: t.binding.clock.now().add(const Duration(seconds: 3)),
          );
        await advance(t, 15000);
        expect(find.byType(DuelMatchPage), findsOneWidget);
        await shot(t, 'cabe_partida_$name');
        server.current = roomOf([myCard, diego, camila, rafael], round: 1);
        await advance(t, 55000);
        expect(find.byType(RoomResultPage), findsOneWidget);
        await shot(t, 'cabe_resultado_$name');
        await tap(t, find.text('SAIR'));
        expect(find.byType(FriendsPage), findsOneWidget);
        await shot(t, 'cabe_amigos_$name');
      });
    }
  });

  group('ligado ao app', () {
    Future<void> start(
      WidgetTester t, [
      Size size = const Size(411, 891),
    ]) async {
      setScreen(t, size);
      await HunterStore().save(const Hunter(name: 'Luiz'));
      await t.pumpWidget(
        PumpArenaApp(
          reminders: _NoReminders(),
          friends: server,
          now: t.binding.clock.now,
        ),
      );
      await advance(t, 1500);
    }

    const invite = RoomInvite(
      room: 'sala',
      size: 4,
      exercise: Exercise.pushUp,
      from: camila,
    );

    testWidgets('o convite chega em qualquer aba e leva à sala', (t) async {
      await start(t);
      expect(find.text('2 online'), findsOneWidget);
      await t.tap(find.text('Mercado'));
      await advance(t, 600);
      server
        ..news = const FriendPulse(online: 2, invites: [invite])
        ..current = roomOf([camila, myCard, null, null], me: 1);
      await advance(t, 10500);
      expect(find.text('Camila chamou você'), findsOneWidget);
      await t.tap(find.text('Jogar'));
      await advance(t, 600);
      await shot(t, 'convite');
      await tap(t, find.text('Entrar'));
      expect(server.calls, contains('joinInvite sala'));
      expect(find.byType(RoomPage), findsOneWidget);
    });

    testWidgets('recusar some na hora', (t) async {
      server.news = const FriendPulse(invites: [invite]);
      await start(t);
      await tap(t, find.bySemanticsLabel('Recusar'));
      expect(find.byType(InviteCard), findsNothing);
      expect(server.calls, contains('decline sala'));
    });

    testWidgets('convite para sala que acabou avisa e some', (t) async {
      server
        ..news = const FriendPulse(invites: [invite])
        ..errors['joinInvite'] = FriendError.noRoom;
      await start(t);
      await tap(t, find.text('Entrar'));
      expect(find.text(FriendError.noRoom.message), findsOneWidget);
      expect(find.byType(InviteCard), findsNothing);
    });

    testWidgets('sem conta não pergunta; ao entrar, começa', (t) async {
      setScreen(t);
      await HunterStore().save(const Hunter(name: 'Luiz'));
      final accounts = FakeAccounts();
      await t.pumpWidget(
        PumpArenaApp(
          reminders: _NoReminders(),
          accounts: accounts,
          friends: server,
          now: t.binding.clock.now,
        ),
      );
      await advance(t, 15000);
      expect(server.calls, isEmpty);
      await t.tap(find.byIcon(Icons.menu));
      await advance(t, 600);
      await t.tap(find.text('Conta'));
      await advance(t, 600);
      await t.enterText(find.byType(TextField), 'ana@b.co');
      await t.pump();
      await t.tap(find.text('RECEBER CÓDIGO'));
      await advance(t, 600);
      await t.enterText(find.byType(TextField), '123456');
      await advance(t, 1500);
      expect(server.count('pulse'), greaterThan(0));
    });

    testWidgets('com o app escondido, não pergunta nada', (t) async {
      await start(t);
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
      }
      final before = server.calls.length;
      await advance(t, 30000);
      expect(server.calls, hasLength(before));
      for (final state in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(state);
      }
      await advance(t, 500);
      expect(server.calls.length, greaterThan(before));
    });

    for (final size in const [Size(411, 891), Size(360, 640), Size(320, 568)]) {
      testWidgets('o botão Amigos cabe em $size', (t) async {
        await start(t, size);
        await shot(t, 'jogar_${size.width.toInt()}');
        await tap(t, find.text('Amigos'));
        expect(find.byType(FriendsPage), findsOneWidget);
      });
    }
  });
}
