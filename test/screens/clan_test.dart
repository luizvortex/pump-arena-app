import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/game_button.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_day.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan_hall.dart';
import 'package:pump_arena/features/clan/domain/clan_war.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';
import 'package:pump_arena/features/clan/presentation/clan_page.dart';
import 'package:pump_arena/features/clan/presentation/clan_words.dart';
import 'package:pump_arena/features/clan/presentation/rift_boss.dart';
import 'package:pump_arena/features/home/presentation/widgets/main_menu.dart';

import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_clans.dart';

/// Para salvar as telas em imagem:
/// flutter test --dart-define=SCREENSHOTS=/pasta test/screens/clan_test.dart
const _outputDir = String.fromEnvironment('SCREENSHOTS');

const _sizes = {
  'normal': (Size(411, 891), 1.0),
  'pequena': (Size(360, 640), 1.3),
  'deitada': (Size(891, 411), 1.0),
};

class _NoReminders implements ReminderScheduler {
  @override
  Future<bool> allowed() async => false;
  @override
  Future<bool> allow() async => false;
  @override
  Future<void> replace(List<PlannedReminder> plan) async {}
}

/// Conta quantas vezes a torre foi lida.
class _CountingDuels extends TrainingDuelGateway {
  int reads = 0;

  @override
  Future<DuelRecord> record() {
    reads++;
    return super.record();
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // O ambiente de teste não carrega a fonte de ícones sozinho.
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  void setScreen(WidgetTester tester, [String name = 'normal']) {
    final (size, scale) = _sizes[name]!;
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    // O monstro respira sem parar; parado, dá para esperar a tela assentar.
    final platform = tester.platformDispatcher
      ..textScaleFactorTestValue = scale
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearAccessibilityFeaturesTestValue);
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

  Future<void> tapSeen(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  final me = people[3].card;

  /// Abre a aba como a casca do app faz, com o menu embaixo.
  Future<ClanHall> open(
    WidgetTester tester,
    FakeClans? server, {
    VoidCallback? onSignIn,
    VoidCallback? onTrain,
    bool settle = true,
  }) async {
    final hall = ClanHall(server ?? FakeClans(), onGold: (_) {});
    addTearDown(hall.dispose);
    void load() => unawaited(hall.open(me, const {}));
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: Scaffold(
          extendBody: true,
          body: ClanPage(
            hall: server == null ? null : hall,
            card: me,
            gold: 725,
            onSignIn: onSignIn,
            onRetry: load,
            onTrain: onTrain ?? () {},
          ),
          bottomNavigationBar: MainMenu(
            selected: MainTab.clan,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    load();
    if (settle) await tester.pumpAndSettle();
    return hall;
  }

  FakeClans searching([ClanHome home = const ClanHome()]) =>
      FakeClans(home)..found = recommended;

  /// Troca de parte do clã, mostrando do começo.
  Future<void> section(WidgetTester tester, String name) async {
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 3000),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  group('sem clã para mostrar', () {
    testWidgets('sem servidor, avisa', (tester) async {
      setScreen(tester);
      await open(tester, null);
      expect(find.text('AINDA SEM SERVIDOR'), findsOneWidget);
    });

    testWidgets('carregando', (tester) async {
      setScreen(tester);
      final server = searching()..gate = Completer();
      await open(tester, server, settle: false);
      await tester.pump();
      expect(find.text('REUNINDO OS CAÇADORES'), findsOneWidget);
      server.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('JUNTE-SE A UM CLÃ'), findsOneWidget);
    });

    testWidgets('sem conta, leva a entrar', (tester) async {
      setScreen(tester);
      var asked = 0;
      await open(
        tester,
        FakeClans()..error = ClanError.signedOut,
        onSignIn: () => asked++,
      );
      await shot(tester, 'c00-sem-conta');
      await tester.tap(find.text('ENTRAR NA CONTA'));
      expect(asked, 1);
    });

    testWidgets('sem internet, tenta de novo', (tester) async {
      setScreen(tester);
      final server = searching()..error = ClanError.offline;
      await open(tester, server);
      expect(find.text('SEM INTERNET'), findsOneWidget);
      server.error = null;
      await tester.tap(find.text('TENTAR DE NOVO'));
      await tester.pumpAndSettle();
      expect(find.text('Corvos do Sul'), findsOneWidget);
    });
  });

  group('procurando clã', () {
    testWidgets('clã que passou a pedir aprovação não dá boas-vindas', (
      tester,
    ) async {
      setScreen(tester);
      // A página abriu com ele aberto; o servidor só guardou o pedido.
      final server = searching();
      server.effects['join'] = () => const ClanHome(sent: {'corvos'});
      await open(tester, server);
      await tapSeen(tester, find.text('Corvos do Sul'));
      await tapSeen(tester, find.text('ENTRAR NO CLÃ'));
      expect(find.text('CANCELAR PEDIDO'), findsOneWidget);
      expect(find.textContaining('Pedido enviado'), findsOneWidget);
      expect(find.textContaining('Bem-vindo'), findsNothing);
    });

    testWidgets('recomenda, busca e filtra', (tester) async {
      setScreen(tester);
      final server = searching();
      await open(tester, server);
      expect(find.text('CLÃS RECOMENDADOS'), findsOneWidget);
      expect(find.text('Coroa de Ferro'), findsOneWidget);
      await shot(tester, 'c01-sem-cla');
      await tapSeen(tester, find.text('Só os de entrada livre'));
      expect(find.text('Coroa de Ferro'), findsNothing);
      await tester.enterText(find.byType(TextField), 'raiz');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(server.calls.last, 'search "raiz" livres');
      expect(find.text('Raiz Antiga'), findsOneWidget);
      expect(find.text('Corvos do Sul'), findsNothing);
      await tester.enterText(find.byType(TextField), '#ABC234');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.textContaining('Nenhum clã encontrado'), findsOneWidget);
      await tapSeen(tester, find.byTooltip('Limpar busca'));
      expect(find.text('Corvos do Sul'), findsOneWidget);
    });

    testWidgets('busca que falha deixa tentar de novo', (tester) async {
      setScreen(tester);
      final server = searching()..errors['search'] = ClanError.offline;
      await open(tester, server);
      expect(find.text(ClanError.offline.message), findsOneWidget);
      server.errors.clear();
      await tapSeen(tester, find.text('TENTAR DE NOVO'));
      expect(find.text('Corvos do Sul'), findsOneWidget);
    });

    testWidgets('vê o clã e entra na hora', (tester) async {
      setScreen(tester);
      final server = searching()..effects['join'] = inClan;
      await open(tester, server);
      await tapSeen(tester, find.text('Corvos do Sul'));
      expect(find.text('Dandara'), findsOneWidget);
      await shot(tester, 'c02-ver-cla');
      await tapSeen(tester, find.text('ENTRAR NO CLÃ'));
      expect(server.calls, contains('join corvos'));
      expect(find.text('Lobos da Noite'), findsOneWidget);
    });

    testWidgets('pede para entrar, vê o pedido e cancela', (tester) async {
      setScreen(tester);
      final server = searching()
        ..effects['join'] = (() => const ClanHome(sent: {'coroa'}))
        ..effects['cancel'] = (() => const ClanHome());
      await open(tester, server);
      await tapSeen(tester, find.text('Coroa de Ferro'));
      expect(find.text('Sua melhor torre precisa de 400 runas'), findsOne);
      await tapSeen(tester, find.text('PEDIR PARA ENTRAR'));
      expect(find.text('CANCELAR PEDIDO'), findsOneWidget);
      await back(tester);
      expect(find.text('PEDIDOS ENVIADOS'), findsOneWidget);
      expect(find.text('Pedido enviado'), findsOneWidget);
      // Uma vez só: não se repete entre os recomendados.
      expect(find.text('Coroa de Ferro'), findsOneWidget);
      await shot(tester, 'c03-pedido');
      await tapSeen(tester, find.text('Coroa de Ferro'));
      await tapSeen(tester, find.text('CANCELAR PEDIDO'));
      expect(find.text('PEDIR PARA ENTRAR'), findsOneWidget);
    });

    testWidgets('faltam runas: a recusa é explicada', (tester) async {
      setScreen(tester);
      final server = searching()..errors['join'] = ClanError.runes;
      await open(tester, server);
      await tapSeen(tester, find.text('Coroa de Ferro'));
      await tapSeen(tester, find.text('PEDIR PARA ENTRAR'));
      expect(find.text(ClanError.runes.message), findsOneWidget);
    });

    testWidgets('clã cheio e clã fechado não têm entrada', (tester) async {
      setScreen(tester);
      final server = FakeClans()
        ..found = const [
          ClanBrief(id: 'f', tag: '#F', name: 'Lotado', count: 30),
          ClanBrief(
            id: 'c',
            tag: '#C',
            name: 'Trancado',
            entry: ClanEntry.closed,
          ),
        ];
      await open(tester, server);
      await tapSeen(tester, find.text('Lotado'));
      await tapSeen(tester, find.text('CLÃ CHEIO'));
      await back(tester);
      await tapSeen(tester, find.text('Trancado'));
      await tapSeen(tester, find.text('FECHADO'));
      expect(server.count('join'), 0);
    });

    testWidgets('quem saiu há pouco vê a espera', (tester) async {
      setScreen(tester);
      final server = searching(
        ClanHome(waitUntil: DateTime.now().add(const Duration(minutes: 42))),
      );
      await open(tester, server);
      expect(find.textContaining('Novo clã em 4'), findsOneWidget);
      expect(find.textContaining('espera 1 hora'), findsOneWidget);
      expect(find.text('FUNDAR MEU CLÃ'), findsNothing);
      await shot(tester, 'c04-espera');
      await tapSeen(tester, find.text('Corvos do Sul'));
      expect(find.text('Espera de quem saiu de um clã'), findsOneWidget);
    });

    testWidgets('funda um clã', (tester) async {
      setScreen(tester);
      final server = searching()..effects['create'] = inClan;
      await open(tester, server);
      await tapSeen(tester, find.text('FUNDAR MEU CLÃ'));
      expect(find.text('Falta escolher o nome'), findsOneWidget);
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'L!');
      await tester.pumpAndSettle();
      expect(find.text('Use pelo menos 3 letras'), findsOneWidget);
      await tester.enterText(fields.first, 'Lobos  da Noite');
      await tester.enterText(fields.last, 'Sem pressa.');
      await tapSeen(tester, find.text('Por pedido'));
      await tapSeen(tester, find.bySemanticsLabel('Aumentar runas'));
      await tapSeen(tester, find.bySemanticsLabel('Aumentar runas'));
      await shot(tester, 'c06-fundar-fim');
      await tapSeen(tester, find.text('Sortear outro'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      await shot(tester, 'c05-fundar');
      await tapSeen(tester, find.widgetWithText(GameButton, 'FUNDAR CLÃ'));
      expect(server.calls, contains('create Luiz'));
      expect(server.draft!.toJson(), {
        'name': 'Lobos da Noite',
        'description': 'Sem pressa.',
        'crest': isA<Map<String, int>>(),
        'entry': 'request',
        'min_runes': 200,
      });
      expect(find.text('Lobos da Noite'), findsOneWidget);
    });

    testWidgets('nome recusado mantém o que foi preenchido', (tester) async {
      setScreen(tester);
      final server = searching()..errors['create'] = ClanError.name;
      await open(tester, server);
      await tapSeen(tester, find.text('FUNDAR MEU CLÃ'));
      await tester.enterText(find.byType(TextField).first, 'Nome Feio');
      await tester.pumpAndSettle();
      await tapSeen(tester, find.widgetWithText(GameButton, 'FUNDAR CLÃ'));
      expect(find.text(ClanError.name.message), findsOneWidget);
      expect(find.text('Nome Feio'), findsWidgets);
    });

    testWidgets('o brasão montado vai com o clã', (tester) async {
      setScreen(tester);
      final server = searching()..effects['create'] = inClan;
      await open(tester, server);
      await tapSeen(tester, find.text('FUNDAR MEU CLÃ'));
      await tester.enterText(find.byType(TextField).first, 'Lobos');
      await tester.pumpAndSettle();
      await tapSeen(tester, find.text('Montar brasão'));
      expect(find.text('BRASÃO DO CLÃ'), findsOneWidget);
      await tapSeen(tester, find.text('Hexágono'));
      await tapSeen(tester, find.text('SALVAR'));
      await tapSeen(tester, find.widgetWithText(GameButton, 'FUNDAR CLÃ'));
      expect(server.draft!.crest.shape, CrestShape.hexagon);
    });

    testWidgets('denuncia um clã com motivo pronto', (tester) async {
      setScreen(tester);
      final server = searching();
      await open(tester, server);
      await tapSeen(tester, find.text('Corvos do Sul'));
      await tapSeen(tester, find.byTooltip('Denunciar clã'));
      await tapSeen(tester, find.text('Descrição ofensiva'));
      expect(server.calls.last, 'report description corvos null');
      expect(find.textContaining('Denúncia enviada'), findsOneWidget);
    });
  });

  group('Fenda', () {
    testWidgets('monstro, marcos, minha parte e quem ajudou', (tester) async {
      setScreen(tester);
      var trained = 0;
      await open(tester, FakeClans(inClan()), onTrain: () => trained++);
      expect(find.text('FÚRIA RUBRA'), findsOneWidget);
      expect(find.text('270 / 1.440'), findsOneWidget);
      expect(find.textContaining('Novo monstro em 2 d 1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Marco de 70%: 75 de ouro, alcançado'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Marco de 100%: 125 de ouro'), findsOne);
      expect(find.text('84 de 120'), findsOneWidget);
      expect(find.text('Luiz · você'), findsOneWidget);
      // Quem não golpeou não é citado.
      expect(find.text('Bento'), findsNothing);
      await shot(tester, 'c10-fenda');
      await tapSeen(tester, find.text('Como funciona a Fenda'));
      await shot(tester, 'c11-regras');
      await back(tester);
      await shot(tester, 'c12-fenda-fim');
      await tapSeen(tester, find.text('TREINAR'));
      expect(trained, 1);
    });

    testWidgets('antes do primeiro golpe', (tester) async {
      setScreen(tester);
      final rested = [
        for (final m in people)
          ClanMember(id: m.id, card: m.card, role: m.role),
      ];
      await open(
        tester,
        FakeClans(
          inClan(
            boss: 1,
            damage: 0,
            reached: 0,
            blows: 0,
            today: 0,
            days: 0,
            enough: false,
            members: rested,
          ),
        ),
      );
      expect(find.text('Esperando o primeiro golpe'), findsOneWidget);
      expect(find.textContaining('Com 60 golpes na semana'), findsOneWidget);
      expect(find.textContaining('A luta começa'), findsOneWidget);
      await shot(tester, 'c13-fenda-nova');
    });

    testWidgets('fechada, e com o teto do dia', (tester) async {
      setScreen(tester);
      await open(
        tester,
        FakeClans(inClan(boss: 2, damage: 1500, reached: 3, today: 120)),
      );
      expect(find.text('FENDA FECHADA'), findsOneWidget);
      expect(find.text('0 / 1.440'), findsOneWidget);
      expect(find.textContaining('Descansar também faz parte'), findsOne);
      await shot(tester, 'c14-fenda-fechada');
    });

    testWidgets('os seis monstros têm arte e nome próprios', (tester) async {
      setScreen(tester);
      for (final boss in RiftBoss.values) {
        await rootBundle.load(boss.asset);
        await open(tester, FakeClans(inClan(boss: boss.index)));
        expect(find.text(boss.title.toUpperCase()), findsOneWidget);
        await shot(tester, 'c15-monstro-${boss.index}');
      }
      expect(RiftBoss.of(8), RiftBoss.values[2]);
    });

    testWidgets('o monstro respira', (tester) async {
      setScreen(tester);
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await open(tester, FakeClans(inClan()), settle: false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('sem internet depois, mantém o que sabia', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan());
      final hall = await open(tester, server);
      server.error = ClanError.offline;
      await hall.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Lobos da Noite'), findsOneWidget);
      expect(find.textContaining('Tocar para atualizar'), findsOneWidget);
    });
  });

  group('Guerra', () {
    testWidgets('o Mestre procura, e pode desistir', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'dandara'))
        ..warEffects['findWar'] = const ClanWarRoom(searching: true)
        ..warEffects['cancelWar'] = const ClanWarRoom();
      await open(tester, server);
      await section(tester, 'GUERRA');
      await shot(tester, 'c60-guerra-nenhuma');
      await tapSeen(tester, find.text('PROCURAR RIVAL'));
      expect(find.text('PROCURANDO RIVAL'), findsOneWidget);
      await shot(tester, 'c61-guerra-procurando');
      await tapSeen(tester, find.text('Parar de procurar'));
      expect(find.text('PROCURAR RIVAL'), findsOneWidget);
      await tapSeen(tester, find.text('Como funciona a guerra'));
      await shot(tester, 'c62-guerra-regras');
    });

    testWidgets('quem não tem cargo só acompanha', (tester) async {
      setScreen(tester);
      await open(tester, FakeClans(inClan(me: 'tome')));
      await section(tester, 'GUERRA');
      expect(find.text('PROCURAR RIVAL'), findsNothing);
      expect(find.textContaining('Vice-Mestre começa'), findsOneWidget);
    });

    testWidgets('em andamento, mostra o placar e leva ao treino', (
      tester,
    ) async {
      setScreen(tester);
      var trained = false;
      final server = FakeClans(inClan(me: 'dandara'))..warRoom = warring();
      await open(tester, server, onTrain: () => trained = true);
      await section(tester, 'GUERRA');
      expect(find.text('812'), findsOneWidget);
      expect(find.text('764'), findsOneWidget);
      expect(find.text('PROCURAR RIVAL'), findsNothing);
      await shot(tester, 'c63-guerra');
      await tapSeen(tester, find.text('TREINAR'));
      expect(trained, isTrue);
      await tester.ensureVisible(find.text('Como funciona a guerra'));
      await tester.pumpAndSettle();
      await shot(tester, 'c64-guerra-quem-ajudou');

      server.warRoom = warring(taking: false, quiet: true);
      await open(tester, server);
      await section(tester, 'GUERRA');
      expect(find.textContaining('depois do começo'), findsOneWidget);
      expect(find.text('Ninguém deu golpe ainda.'), findsNWidgets(2));
      await shot(tester, 'c65-guerra-quieta');
    });

    testWidgets('o fim mostra o resultado e deixa começar outra', (
      tester,
    ) async {
      setScreen(tester);
      for (final (result, title) in [
        (WarResult.won, 'VITÓRIA'),
        (WarResult.draw, 'EMPATE'),
        (WarResult.lost, 'DERROTA'),
      ]) {
        await open(
          tester,
          FakeClans(inClan(me: 'dandara'))
            ..warRoom = warring(
              result: result,
              blows: result == WarResult.draw ? 20 : 156,
            ),
        );
        await section(tester, 'GUERRA');
        expect(find.text(title), findsOneWidget);
        expect(find.text('PROCURAR RIVAL'), findsOneWidget);
        await shot(tester, 'c66-guerra-${result.name}');
      }
    });

    testWidgets('sem internet, dá para tentar de novo', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'dandara'))
        ..errors['war'] = ClanError.offline;
      await open(tester, server);
      await section(tester, 'GUERRA');
      server.errors.clear();
      await tapSeen(tester, find.text('Tentar de novo'));
      expect(find.text('PROCURAR RIVAL'), findsOneWidget);
    });
  });

  group('Membros', () {
    const acts = [
      'Passar a liderança',
      'Promover a Vice-Mestre',
      'Promover a Capitão',
      'Rebaixar a Capitão',
      'Rebaixar a Caçador',
      'Expulsar do clã',
    ];

    /// Os botões que cada um vê ao tocar em alguém, por posição em [acts].
    const powers = {
      'dandara': {
        'Ícaro': [0, 3, 5],
        'Yara': [1, 4, 5],
        'Tomé': [2, 5],
      },
      'icaro': {
        'Dandara': <int>[],
        'Yara': [4, 5],
        'Tomé': [2, 5],
      },
      'yara': {
        'Dandara': <int>[],
        'Ícaro': <int>[],
        'Tomé': [5],
      },
      'luiz': {'Dandara': <int>[], 'Yara': <int>[], 'Tomé': <int>[]},
    };
    for (final MapEntry(key: who, value: targets) in powers.entries) {
      testWidgets('o que $who pode fazer', (tester) async {
        setScreen(tester);
        await open(tester, FakeClans(inClan(me: who)));
        await section(tester, 'MEMBROS');
        expect(
          find.text('QUEREM ENTRAR'),
          who == 'luiz' ? findsNothing : findsOneWidget,
        );
        await shot(tester, 'c20-membros-$who');
        for (final MapEntry(key: name, value: allowed) in targets.entries) {
          await tapSeen(tester, find.text(name));
          for (final (i, act) in acts.indexed) {
            expect(
              find.text(act),
              allowed.contains(i) ? findsOneWidget : findsNothing,
              reason: '$who sobre $name: $act',
            );
          }
          expect(find.text('Denunciar'), findsOneWidget);
          await shot(tester, 'c21-$who-$name');
          await back(tester);
        }
      });
    }

    testWidgets('promove direto; expulsar e passar pedem certeza', (
      tester,
    ) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'dandara'));
      await open(tester, server);
      await section(tester, 'MEMBROS');
      await tapSeen(tester, find.text('Tomé'));
      await tapSeen(tester, find.text('Promover a Capitão'));
      expect(server.calls, contains('role tome true'));
      expect(find.text('Tomé agora é Capitão'), findsOneWidget);

      await tapSeen(tester, find.text('Yara'));
      await tapSeen(tester, find.text('Expulsar do clã'));
      await shot(tester, 'c22-expulsar');
      await tapSeen(tester, find.text('Voltar'));
      expect(server.count('kick'), 0);
      await tapSeen(tester, find.text('Yara'));
      await tapSeen(tester, find.text('Expulsar do clã'));
      await tapSeen(tester, find.text('Expulsar'));
      expect(server.calls, contains('kick yara'));

      await tapSeen(tester, find.text('Ícaro'));
      await tapSeen(tester, find.text('Passar a liderança'));
      expect(server.calls, isNot(contains('role icaro true')));
      await tapSeen(tester, find.text('Passar'));
      expect(server.calls, contains('role icaro true'));
    });

    testWidgets('o Capitão espera entre expulsões', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'yara'))
        ..errors['kick'] = ClanError.limit;
      await open(tester, server);
      await section(tester, 'MEMBROS');
      await tapSeen(tester, find.text('Tomé'));
      expect(find.textContaining('1 a cada 20 minutos'), findsOneWidget);
      await tapSeen(tester, find.text('Expulsar do clã'));
      await tapSeen(tester, find.text('Expulsar'));
      expect(find.text(ClanError.limit.message), findsOneWidget);
    });

    testWidgets('aceita e recusa pedidos', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'yara'));
      await open(tester, server);
      // O aviso na Fenda leva aos pedidos.
      await tapSeen(tester, find.text('1 Caçador quer entrar no clã'));
      await tapSeen(tester, find.bySemanticsLabel('Recusar Aisha'));
      expect(server.calls, contains('answer r1 false'));
      await tapSeen(tester, find.bySemanticsLabel('Aceitar Aisha'));
      expect(server.calls, contains('answer r1 true'));
      expect(find.text('Aisha entrou no clã'), findsOneWidget);
    });

    testWidgets('denuncia uma pessoa', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan());
      await open(tester, server);
      await section(tester, 'MEMBROS');
      await tapSeen(tester, find.text('Tomé'));
      await tapSeen(tester, find.text('Denunciar'));
      expect(find.text('Descrição ofensiva'), findsNothing);
      await shot(tester, 'c23-denuncia');
      await tapSeen(tester, find.text('Trapaça'));
      expect(server.calls.last, 'report cheating lobos tome');
    });
  });

  group('Mural', () {
    testWidgets('avisos, frases e fôlego', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan());
      await open(tester, server);
      await section(tester, 'MURAL');
      expect(find.text('A Fenda vai fechar!'), findsOneWidget);
      expect(find.text('Marco de 70% da Fenda alcançado'), findsOneWidget);
      expect(find.text('Bento entrou no clã'), findsOneWidget);
      expect(find.text('Você doou'), findsOneWidget);
      await shot(tester, 'c30-mural');
      await tapSeen(tester, find.text('FALAR'));
      await shot(tester, 'c31-frases');
      await tapSeen(tester, find.text(clanPhrases[8]));
      expect(server.calls, contains('say 8'));
      await tapSeen(tester, find.text('DOAR'));
      expect(server.calls, contains('give a1'));
      expect(find.text('Fôlego doado a Yara. +10 de ouro'), findsOneWidget);
      await tapSeen(tester, find.text('PEDIR FÔLEGO'));
      await shot(tester, 'c32-pedir');
      await tapSeen(tester, find.text('2'));
      expect(server.calls, contains('ask 2'));
    });

    testWidgets('sem fôlego para doar, explica', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan())..errors['give'] = ClanError.noBreath;
      await open(tester, server);
      await section(tester, 'MURAL');
      await tapSeen(tester, find.text('DOAR'));
      expect(find.text(ClanError.noBreath.message), findsOneWidget);
    });

    testWidgets('com o limite do dia e a espera do pedido', (tester) async {
      setScreen(tester);
      final server = FakeClans(
        inClan(giftsLeft: 0, askWait: const Duration(hours: 6, minutes: 30)),
      );
      await open(tester, server);
      await section(tester, 'MURAL');
      expect(find.textContaining('De novo em 6 h'), findsOneWidget);
      expect(find.textContaining('doações de hoje já foram'), findsOneWidget);
      await tapSeen(tester, find.text('DOAR'));
      await tapSeen(tester, find.text('PEDIR FÔLEGO'));
      expect(server.count('give') + server.count('ask'), 0);
    });

    testWidgets('mural vazio', (tester) async {
      setScreen(tester);
      await open(tester, FakeClans(inClan(lines: const [], open: const [])));
      await section(tester, 'MURAL');
      expect(find.textContaining('em branco'), findsOneWidget);
    });
  });

  group('ajustes', () {
    Future<void> openSettings(WidgetTester tester) =>
        tapSeen(tester, find.bySemanticsLabel('Ajustes do clã'));

    testWidgets('Mestre edita, passa a liderança e desfaz', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan(me: 'dandara'))
        ..effects['disband'] = (() => const ClanHome());
      await open(tester, server);
      await openSettings(tester);
      await shot(tester, 'c40-ajustes');
      await tapSeen(tester, find.text('Editar clã e brasão'));
      expect(find.text('Ninguém caça sozinho.'), findsOneWidget);
      await tapSeen(tester, find.text('Fechado'));
      await tapSeen(tester, find.text('SALVAR'));
      expect(server.draft!.entry, ClanEntry.closed);
      expect(server.draft!.crest, wolves);

      await tapSeen(tester, find.text('Passar a liderança'));
      await tapSeen(tester, find.text('Ícaro'));
      await tapSeen(tester, find.text('Passar'));
      expect(server.calls, contains('role icaro true'));

      await tapSeen(tester, find.text('Desfazer o clã'));
      await tapSeen(tester, find.text('Voltar'));
      expect(server.count('disband'), 0);
      await tapSeen(tester, find.text('Desfazer o clã'));
      await tapSeen(tester, find.text('Desfazer o clã').last);
      expect(server.count('disband'), 1);
      expect(find.text('JUNTE-SE A UM CLÃ'), findsOneWidget);
    });

    testWidgets('Vice-Mestre edita, mas não desfaz', (tester) async {
      setScreen(tester);
      await open(tester, FakeClans(inClan(me: 'icaro')));
      await openSettings(tester);
      expect(find.text('Editar clã e brasão'), findsOneWidget);
      expect(find.text('Passar a liderança'), findsNothing);
      expect(find.text('Desfazer o clã'), findsNothing);
    });

    testWidgets('Caçador só sai ou denuncia, e a saída explica', (
      tester,
    ) async {
      setScreen(tester);
      final server = FakeClans(inClan())
        ..found = recommended
        ..effects['leave'] = (() =>
            ClanHome(waitUntil: DateTime.now().add(ClanHome.wait)));
      await open(tester, server);
      await openSettings(tester);
      expect(find.text('Editar clã e brasão'), findsNothing);
      await tapSeen(tester, find.text('Sair do clã'));
      expect(find.textContaining('espera é de 1 hora'), findsOneWidget);
      await shot(tester, 'c41-sair');
      await tapSeen(tester, find.text('Sair do clã').last);
      expect(server.count('leave'), 1);
      expect(find.textContaining('Novo clã em'), findsOneWidget);
    });

    testWidgets('expulso com os ajustes abertos', (tester) async {
      setScreen(tester);
      final server = FakeClans(inClan());
      final hall = await open(tester, server);
      await openSettings(tester);
      server.state = const ClanHome();
      await hall.refresh();
      await tester.pumpAndSettle();
      expect(find.text('Você não está mais neste clã.'), findsOneWidget);
    });
  });

  group('ligado ao app', () {
    setUp(
      () => SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty(),
    );

    // No dia do clã, que começa às 3h UTC, e não no do aparelho.
    Future<void> record(int reps, {int minute = 0}) {
      final today = clanDay(DateTime.now());
      return ProgressStore().record(
        Workout(
          startedAt: today.add(Duration(hours: 3, minutes: minute)),
          reps: {Exercise.pushUp: reps},
          cleared: false,
        ),
      );
    }

    Future<void> start(
      WidgetTester tester,
      FakeClans server, {
      _CountingDuels? duels,
    }) async {
      setScreen(tester);
      await HunterStore().save(const Hunter(name: 'Luiz'));
      await tester.pumpWidget(
        PumpArenaApp(reminders: _NoReminders(), clans: server, duels: duels),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('manda o dia ao abrir a aba e soma o ouro', (tester) async {
      await record(20);
      final server = FakeClans(inClan());
      await start(tester, server);
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      expect(find.text('Lobos da Noite'), findsOneWidget);
      expect(server.struck, {Exercise.pushUp: 20});
      expect((await ProgressStore().load()).clanGold, 125);
      // A aparência do aparelho vai junto, uma vez só.
      expect(server.count('card'), 1);
      final strikes = server.count('strike');

      // Nada mudou: não manda de novo.
      await tester.tap(find.text('Jogar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      expect(server.count('strike'), strikes);
      expect(server.count('card'), 1);

      // Treinou mais: o total do dia vai outra vez.
      await record(10, minute: 5);
      await tester.tap(find.text('Jogar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      expect(server.struck, {Exercise.pushUp: 30});
    });

    testWidgets('manda ao voltar de outra tela, mesmo fora da aba', (
      tester,
    ) async {
      final server = FakeClans(inClan());
      await start(tester, server);
      expect(server.count('strike'), 0);
      await tester.tap(find.text('Portais'));
      await tester.pumpAndSettle();
      await record(12);
      await back(tester);
      expect(server.struck, {Exercise.pushUp: 12});
    });

    testWidgets('sair do treino pelo voltar manda os golpes', (tester) async {
      final server = FakeClans(inClan());
      await start(tester, server);
      Future<void> advance(int seconds) async {
        for (var i = 0; i < seconds * 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => WorkoutPage(source: SimulatedPoseSource()),
          ),
        ),
      );
      await advance(9);
      // O treino só é guardado no fim da volta, depois de a casca aparecer.
      navigator.pop();
      await advance(5);
      final saved = (await ProgressStore().load()).workouts.single;
      expect(saved.total, greaterThan(0));
      expect(server.struck, saved.reps);
      expect(server.count('strike'), 1);
    });

    testWidgets('sem internet, o golpe vai na próxima vez', (tester) async {
      await record(20);
      final server = FakeClans(inClan())..error = ClanError.offline;
      await start(tester, server);
      expect(find.text(ClanError.offline.message), findsNothing);
      server.error = null;
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      expect(server.struck, {Exercise.pushUp: 20});
    });

    testWidgets('sem conta, zera o ouro e leva a entrar', (tester) async {
      await ProgressStore().setClanGold(500);
      final server = FakeClans()..error = ClanError.signedOut;
      await start(tester, server);
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      expect((await ProgressStore().load()).clanGold, 0);
      expect(find.text('ENTRAR NA CONTA'), findsOneWidget);
    });

    testWidgets('voltar a Jogar relê o fôlego', (tester) async {
      final duels = _CountingDuels();
      await start(tester, FakeClans(inClan()), duels: duels);
      await tester.tap(find.text('RANQUEADA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clã'));
      await tester.pumpAndSettle();
      final before = duels.reads;
      await tester.tap(find.text('Jogar'));
      await tester.pumpAndSettle();
      expect(duels.reads, before + 1);
    });
  });

  for (final name in ['pequena', 'deitada']) {
    testWidgets('tudo cabe na tela $name', (tester) async {
      setScreen(tester, name);
      await open(tester, searching(const ClanHome(sent: {'coroa'})));
      await shot(tester, 'c50-$name-sem-cla');
      await tapSeen(tester, find.text('Coroa de Ferro'));
      await shot(tester, 'c51-$name-ver');
      await back(tester);
      await tapSeen(tester, find.text('FUNDAR MEU CLÃ'));
      await shot(tester, 'c52-$name-fundar');
      await back(tester);

      await open(tester, FakeClans(inClan(me: 'dandara')));
      await shot(tester, 'c53-$name-fenda');
      await tapSeen(tester, find.text('Como funciona a Fenda'));
      await back(tester);
      await shot(tester, 'c54-$name-fenda-fim');
      await section(tester, 'GUERRA');
      await shot(tester, 'c54b-$name-guerra-nenhuma');
      await tapSeen(tester, find.text('Como funciona a guerra'));
      await back(tester);
      await section(tester, 'MEMBROS');
      await shot(tester, 'c55-$name-membros');
      await tapSeen(tester, find.text('Yara'));
      await shot(tester, 'c56-$name-pessoa');
      await back(tester);
      await section(tester, 'MURAL');
      await shot(tester, 'c57-$name-mural');
      await tapSeen(tester, find.bySemanticsLabel('Ajustes do clã'));
      await shot(tester, 'c58-$name-ajustes');

      await open(tester, FakeClans(inClan())..warRoom = warring());
      await section(tester, 'GUERRA');
      await shot(tester, 'c67-$name-guerra');
    });
  }
}
