import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/camera/photo_camera.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/account/domain/save_data.dart';
import 'package:pump_arena/features/combat/domain/battle_rule.dart';
import 'package:pump_arena/features/combat/domain/enemy.dart';
import 'package:pump_arena/features/account/presentation/pages/account_page.dart';
import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/duel/presentation/widgets/mode_card.dart';
import 'package:pump_arena/features/dungeon/data/daily_portal_store.dart';
import 'package:pump_arena/features/dungeon/data/dungeon_progress_store.dart';
import 'package:pump_arena/features/dungeon/domain/daily_portal.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_progress.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon_run.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/daily_portal_page.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/dungeon_opening_page.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/dungeon_page.dart';
import 'package:pump_arena/features/dungeon/presentation/pages/portals_page.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/floating_portal.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/daily_portal_card.dart';
import 'package:pump_arena/features/face/domain/face_camera.dart';
import 'package:pump_arena/features/face/presentation/pages/face_scan_page.dart';
import 'package:pump_arena/features/food/domain/food.dart';
import 'package:pump_arena/features/food/domain/food_camera.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/food/presentation/pages/food_page.dart';
import 'package:pump_arena/features/food/presentation/pages/food_scan_page.dart';
import 'package:pump_arena/features/food/presentation/pages/meal_page.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/pose_source.dart';
import 'package:pump_arena/features/pose/presentation/pages/position_guide_page.dart';
import 'package:pump_arena/features/pose/domain/rep_counter.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_summary_page.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/attribute.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:pump_arena/features/reminders/domain/reminder_plan.dart';
import 'package:pump_arena/features/reminders/domain/reminder_scheduler.dart';
import 'package:pump_arena/features/rank/domain/rank.dart';
import 'package:pump_arena/features/rank/presentation/pages/rank_page.dart';
import 'package:pump_arena/features/ranked/domain/breath.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';
import 'package:pump_arena/features/ranked/presentation/pages/season_page.dart';
import 'package:pump_arena/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_accounts.dart';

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

/// Sorteio com resultado combinado.
class _Draw implements Random {
  _Draw(this.value);

  final int value;

  @override
  int nextInt(int max) => value % max;
  @override
  double nextDouble() => throw UnimplementedError();
  @override
  bool nextBool() => throw UnimplementedError();
}

/// Servidor de duelos que só sabe da torre.
class _Tower extends TrainingDuelGateway {
  _Tower(this.towers);

  DuelRecord? towers;
  DuelError error = DuelError.signedOut;

  @override
  bool get training => false;

  @override
  Future<DuelRecord> record() async => towers ?? (throw DuelFailure(error));
}

/// [wait] é quanto falta para o fôlego encher.
DuelRecord _towers({int pushUp = 655, Duration wait = Duration.zero}) =>
    DuelRecord(
      modes: {
        Exercise.pushUp: Ranked(runes: pushUp, gold: 450),
        Exercise.sitUp: const Ranked(runes: 210, gold: 150),
        Exercise.squat: const Ranked(runes: 30),
      },
      breath: Breath(DateTime.now().add(wait)),
    );

class _FakeReminders implements ReminderScheduler {
  bool permission = true;
  List<PlannedReminder> plan = const [];

  @override
  Future<bool> allowed() async => permission;

  @override
  Future<bool> allow() async => permission;

  @override
  Future<void> replace(List<PlannedReminder> plan) async => this.plan = plan;
}

class _FakeFoodCamera implements FoodCamera {
  _FakeFoodCamera(this.seen, {this.error});

  final Set<Food> seen;
  final CameraError? error;

  @override
  Future<void> start() async {
    if (error case final e?) throw CameraFailure(e);
  }

  @override
  Widget preview(BuildContext context) => const ColoredBox(
    color: Color(0xFF3A4256),
    child: Icon(Icons.dinner_dining, size: 220, color: Color(0xFF56607A)),
  );
  @override
  Future<Set<Food>?> capture() async => seen;
  @override
  Future<void> dispose() async {}
}

class _FakeFaceCamera implements FaceCamera {
  _FakeFaceCamera({this.error});

  final CameraError? error;
  Avatar? result;
  bool disposed = false;

  @override
  Future<void> start() async {
    if (error case final e?) throw CameraFailure(e);
  }

  @override
  Widget preview(BuildContext context) => const ColoredBox(
    color: Color(0xFF3A4256),
    child: Icon(Icons.person, size: 260, color: Color(0xFF56607A)),
  );
  @override
  Future<Avatar?> capture() async => result;
  @override
  Future<void> dispose() async => disposed = true;
}

/// Rola até o alvo e toca nele.
Future<void> tapSeen(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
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

  /// Deixa o Flame carregar a imagem do inimigo, que usa tempo real.
  Future<void> loadSprites(WidgetTester tester) async {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
  }

  /// Avança até [finder] aparecer.
  Future<void> until(WidgetTester tester, Finder finder, {int max = 30}) async {
    for (var t = 0; t < max * 1000 && finder.evaluate().isEmpty; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(finder, findsOneWidget);
    await loadSprites(tester);
  }

  /// Inimigo com [full] de vida que já levou golpe. O dano exato é conferido
  /// nos testes da luta.
  Finder hurt(int full) =>
      find.textContaining(RegExp('^(?!$full )[0-9,]+ / $full\$'));

  // Sem críticos, a menos que o teste peça.
  Widget dungeonPage({
    List<List<Enemy>> waves = const [
      [Enemy.goblinBatedor],
      [Enemy.goblinDardo],
    ],
    List<double> rolls = const [0.9],
    double aspectRatio = 2 / 3,
    bool Function(double seconds)? isResting,
    ValueChanged<int>? onDefeated,
    String? scene,
  }) {
    final run = DungeonRun(
      Dungeon(
        id: 'teste',
        name: 'Caverna dos Goblins',
        rank: 'E',
        reveal: DungeonReveal.eyes,
        floors: [
          DungeonFloor(
            scene:
                scene ??
                (waves.last.last.isBoss
                    ? 'sala-goblin-boss.webp'
                    : 'caverna-goblins.webp'),
            trioChance: 0,
            enemies: [for (final wave in waves) ...wave],
          ),
        ],
      ),
      groups: [for (final wave in waves) wave.length],
      random: _Rolls(rolls),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: WorkoutPage(
        source: SimulatedPoseSource(
          aspectRatio: aspectRatio,
          isResting: isResting,
          exercise: () => run.exercise,
        ),
        onDefeated: onDefeated,
        run: run,
      ),
    );
  }

  /// Segura o selo até o anel fechar.
  Future<void> holdSeal(WidgetTester tester) async {
    final press = await tester.startGesture(
      tester.getCenter(find.text('Segure para entrar')),
    );
    await advance(tester, 500);
    await shot(tester, 'o02-portal-1');
    await advance(tester, 600);
    await shot(tester, 'o02-portal-2');
    await advance(tester, 300);
    await shot(tester, 'o02-portal-3');
    await advance(tester, 300);
    await press.up();
    await advance(tester, 600);
  }

  testWidgets('apresentação: da história ao primeiro portal', (tester) async {
    await setScreen(tester, portrait);
    final camera = _FakeFaceCamera();
    await tester.pumpWidget(
      PumpArenaApp(
        openFaceCamera: () => camera,
        reminders: _FakeReminders(),
        random: _Draw(2),
      ),
    );
    await tester.pump();
    Future<void> next(String label) async {
      await tester.tap(find.text(label));
      await advance(tester, 1500);
    }

    bool canContinue() =>
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

    await advance(tester, 500);
    await shot(tester, 'o01-logo');
    await tester.tap(find.text('COMEÇAR'));
    for (var i = 1; i <= 5; i++) {
      await advance(tester, 4500);
      await shot(tester, 'o02-historia-$i');
      if (i < 5) await tester.tapAt(const Offset(200, 300));
    }
    // Soltar antes da hora não vale.
    final press = await tester.startGesture(
      tester.getCenter(find.text('Segure para entrar')),
    );
    await advance(tester, 600);
    await press.up();
    await advance(tester, 600);
    expect(find.text('Segure para entrar'), findsOneWidget);
    await holdSeal(tester);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(canContinue(), isFalse);
    await tester.enterText(find.byType(TextField), ' Luiz ');
    await tester.pump();
    await shot(tester, 'o03-nome');

    await next('CONTINUAR');
    await tester.tap(find.byIcon(Icons.add).at(1));
    await tester.tap(find.byIcon(Icons.remove).at(2));
    await tester.tap(find.byIcon(Icons.remove).at(2));
    await tester.pump();
    expect(find.textContaining('171'), findsOneWidget);
    expect(find.textContaining('68'), findsOneWidget);
    await shot(tester, 'o04-corpo');

    await next('CONTINUAR');
    expect(canContinue(), isFalse);
    await tester.tap(find.text('Ganhar massa'));
    await advance(tester, 300);
    await shot(tester, 'o05-objetivo');
    await next('CONTINUAR');
    expect(canContinue(), isFalse);
    await tester.tap(find.text('Estou voltando'));
    await tester.tap(find.text('4'));
    await tester.pump();
    await shot(tester, 'o06-ritmo');
    await next('CONTINUAR');
    expect(find.text('Caminho até 71 kg'), findsOneWidget);
    await shot(tester, 'o07-graficos');

    await next('CONTINUAR');
    await shot(tester, 'o08-avatar');
    expect(find.text('Barba'), findsOneWidget);
    await tester.tap(find.text('FEMININO'));
    await advance(tester, 300);
    expect(find.text('Barba'), findsNothing);
    await shot(tester, 'o08b-feminino');
    await tester.tap(find.text('Criar com minha foto'));
    await advance(tester, 600);
    await tester.tap(find.text('TIRAR FOTO'));
    await advance(tester, 700);
    await shot(tester, 'o09-leitura');
    await advance(tester, 2000);
    // Sem rosto na foto, explica e deixa tentar de novo.
    expect(find.textContaining('Não encontrei um rosto'), findsOneWidget);
    camera.result = const Avatar(
      hair: HairStyle.long,
      hairColor: 2,
      skin: 5,
      face: FaceShape.sharp,
    );
    await tester.tap(find.text('TIRAR FOTO'));
    await advance(tester, 3000);
    expect(camera.disposed, isTrue);
    await tester.ensureVisible(find.text('Extras'));
    await tester.tap(find.text('Extras'));
    await tester.pump();
    await tester.ensureVisible(find.text('Brinco'));
    await tester.tap(find.text('Brinco'));
    await advance(tester, 300);
    await shot(tester, 'o10-avatar-pronto');

    await next('CONTINUAR');
    await shot(tester, 'o11-sorteio');
    await tester.tap(find.text('REVELAR MINHA CLASSE'));
    await advance(tester, 700);
    expect(canContinue(), isFalse);
    await advance(tester, 4500);
    expect(find.text('BÁRBARO'), findsOneWidget);
    await shot(tester, 'o12-classe');

    // Uma troca grátis; a seguinte mostra o preço e não cobra nada.
    await tester.ensureVisible(find.text('Sortear de novo · Grátis'));
    await tester.tap(find.text('Sortear de novo · Grátis'));
    await advance(tester, 700);
    expect(canContinue(), isFalse);
    await shot(tester, 'o12b-trocando');
    await advance(tester, 4500);
    expect(find.text('GUERREIRO'), findsOneWidget);
    await shot(tester, 'o12c-trocada');
    final paid = find.text('Escolher minha classe · R\$ 9,99');
    await tester.ensureVisible(paid);
    await tester.tap(paid);
    await advance(tester, 600);
    await tester.tap(find.text('Monge'));
    await advance(tester, 400);
    await shot(tester, 'o12e-escolha');
    await tester.ensureVisible(find.text('SER MONGE · R\$ 9,99'));
    await tester.tap(find.text('SER MONGE · R\$ 9,99'));
    await advance(tester, 600);
    expect(find.textContaining('Nada foi cobrado'), findsOneWidget);
    expect(find.text('GUERREIRO'), findsOneWidget);
    await shot(tester, 'o12d-paga');
    await advance(tester, 5000);

    await next('CONTINUAR');
    await loadSprites(tester);
    await advance(tester, 2500);
    await shot(tester, 'o13-golpe');
    await next('CONTINUAR');
    await shot(tester, 'o14-cuidados');
    // Voltar mantém o que foi escolhido.
    await tester.binding.handlePopRoute();
    await advance(tester, 600);
    await tester.binding.handlePopRoute();
    await advance(tester, 600);
    expect(find.text('GUERREIRO'), findsOneWidget);
    await next('CONTINUAR');
    await next('CONTINUAR');
    await next('ENTENDI');
    expect(find.text('LUIZ'), findsOneWidget);
    expect(find.text('Ainda não revelado'), findsOneWidget);
    await shot(tester, 'o15-carta');

    await tester.tap(find.text('ENTRAR NO PORTAL'));
    await loadSprites(tester);
    await advance(tester, 8000);
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NO ANDAR 1'), findsOneWidget);

    final saved = (await HunterStore().load())!;
    expect(saved.name, 'Luiz');
    expect(
      (saved.heightCm, saved.weightKg, saved.targetWeightKg),
      (171, 68, 71),
    );
    expect(saved.experience, Experience.returning);
    expect(saved.daysPerWeek, 4);
    expect(saved.hunterClass, HunterClass.warrior);
    // A foto troca o rosto, não o corpo escolhido.
    expect(saved.avatar.body, BodyType.female);
    expect(saved.avatar.hair, HairStyle.long);
    expect(saved.avatar.extra, Extra.earring);

    // Quem já se registrou abre direto no início.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Luiz'), findsOneWidget);
    await shot(tester, 'o16-inicio');
    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    expect(find.text('LUIZ'), findsOneWidget);
    await shot(tester, 'o17-cacador');
    await tester.ensureVisible(find.text('Treinos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treinos'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Refazer registro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refazer registro'));
    await advance(tester, 300);
    expect(find.text('COMEÇAR'), findsOneWidget);
  });

  testWidgets('menu leva a todas as telas', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await DungeonProgressStore().save(
      Dungeon.cavernaDosGoblins,
      const DungeonProgress(cleared: 2, defeated: {2: 3}),
    );
    // Dez dias de treino, até ontem.
    final now = DateTime.now();
    for (var i = 10; i > 0; i--) {
      await ProgressStore().record(
        Workout(
          startedAt: DateTime(now.year, now.month, now.day - i, 9),
          reps: {Exercise.pushUp: 34 - 2 * i, Exercise.squat: 6},
          cleared: true,
        ),
      );
    }
    await tester.pumpWidget(
      PumpArenaApp(
        reminders: _FakeReminders(),
        duels: _Tower(_towers(wait: const Duration(minutes: 28))),
      ),
    );
    await tester.pumpAndSettle();
    // O portal mostra o progresso de verdade.
    expect(find.text('Andar 3 de 5'), findsOneWidget);
    expect(find.text('CONTINUAR'), findsOneWidget);
    await shot(tester, 'h1-campanha');
    // O próximo portal existe, mas está trancado.
    await tester.tap(find.byTooltip('Próximo portal'));
    await tester.pumpAndSettle();
    expect(find.text('CRIPTA DOS ESQUELETOS'), findsOneWidget);
    expect(find.text('TRANCADO'), findsOneWidget);
    await shot(tester, 'h1b-trancado');
    // Cada um diz qual é preciso conquistar antes.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Próximo portal'));
      await tester.pumpAndSettle();
    }
    expect(find.text('PORTAL 4 DE 10'), findsOneWidget);
    expect(
      find.text('Conquiste o Covil do Slime Gigante para abrir'),
      findsOneWidget,
    );
    expect(find.text('TRANCADO'), findsOneWidget);
    await shot(tester, 'h1b-quarto');
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Portal anterior'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Portal anterior'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('RANQUEADA'));
    await tester.pumpAndSettle();
    expect(find.text('ANDAR 4'), findsOneWidget);
    expect(find.text('655 runas'), findsOneWidget);
    expect(find.textContaining('Fôlego 3 de 5 · +1 em '), findsOneWidget);
    // O ouro das três torres.
    expect((await ProgressStore().load()).towerGold, 600);
    await shot(tester, 'h1c-ranqueada');
    // Cada modo tem as suas runas.
    await tester.tap(find.text('Flexão'));
    await tester.pumpAndSettle();
    expect(find.text('30 runas · Andar 1'), findsOneWidget);
    await shot(tester, 'h1g-modos');
    await tester.tap(find.text('ABDOMINAL'));
    await tester.pumpAndSettle();
    expect(find.text('ANDAR 2'), findsOneWidget);
    expect(find.text('210 runas'), findsOneWidget);
    await shot(tester, 'h1h-abdominal');
    await tester.tap(find.text('Abdominal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AGACHAMENTO'));
    await tester.pumpAndSettle();
    await shot(tester, 'h1i-agachamento');
    await tester.tap(find.text('Agachamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FLEXÃO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Andares'));
    await tester.pumpAndSettle();
    expect(find.text('Faltam 25'), findsOneWidget);
    await shot(tester, 'h1d-andares');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // Tocar na ilha leva ao mesmo lugar.
    await tester.tap(find.byType(FloatingPortal));
    await tester.pumpAndSettle();
    expect(find.text('Você · 655'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('CAMPANHA'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clã'));
    await tester.pumpAndSettle();
    expect(find.text('AINDA SEM SERVIDOR'), findsOneWidget);
    await shot(tester, 'h1e-cla');

    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    expect(find.text('BAÚ DO DIA'), findsOneWidget);
    await shot(tester, 'h2-missoes');

    await tapSeen(tester, find.text('SEMANA'));
    await shot(tester, 'h2b-semana');

    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portais'));
    await tester.pumpAndSettle();
    await shot(tester, 'h3-portais');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    await shot(tester, 'h4-mercado');
    await tapSeen(tester, find.text('GRÁTIS'));
    expect(find.text('1020'), findsOneWidget);
    expect(find.text('Amanhã'), findsOneWidget);
    await tapSeen(tester, find.text('Moletom'));
    await shot(tester, 'h4g-visual');
    await tester.tap(find.text('COMPRAR POR 600'));
    await tester.pumpAndSettle();
    expect(find.text('É seu'), findsOneWidget);
    await tapSeen(tester, find.text('CAÇADORES'));
    expect(find.text('Espada do Rei'), findsOneWidget);
    await shot(tester, 'h4h-cacadores');
    // Caro demais para o ouro de teste.
    await tapSeen(tester, find.text('Espada do Rei'));
    expect(find.text('FALTAM 3780 DE OURO'), findsOneWidget);
    await shot(tester, 'h4a-sem-ouro');
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('Botas de trilha'));
    await shot(tester, 'h4c-comprar');
    await tester.tap(find.text('COMPRAR POR 110'));
    await tester.pumpAndSettle();
    expect(find.text('Botas de trilha'), findsNothing);
    expect(find.text('310'), findsOneWidget);
    await tapSeen(tester, find.text('VENDER'));
    await shot(tester, 'h4d-vender');
    await tapSeen(tester, find.text('Botas de trilha'));
    await shot(tester, 'h4e-anunciar');
    await tester.tap(find.text('ANUNCIAR POR 120'));
    await tester.pumpAndSettle();
    expect(find.text('120 de ouro · faltam 7 dias'), findsOneWidget);
    await tapSeen(tester, find.text('Espada curta'));
    await tester.tap(find.text('Vender já ao mercador por 48'));
    await tester.pumpAndSettle();
    expect(find.text('358'), findsOneWidget);
    await tapSeen(tester, find.text('Botas simples'));
    expect(find.textContaining('não pode ser vendido'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('MERCADO'));
    await tester.pumpAndSettle();
    await shot(tester, 'h4f-anuncios');
    await tester.tap(find.byTooltip('Cancelar anúncio'));
    await tester.pumpAndSettle();
    expect(find.text('SEUS ANÚNCIOS'), findsNothing);

    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    await shot(tester, 'h5-cacador');
    await tester.tap(find.bySemanticsLabel('Lâmina do Goblin, Raro'));
    await tester.pumpAndSettle();
    expect(find.text('RARO · Arma'), findsOneWidget);
    await shot(tester, 'h4b-item');
    await tester.tap(find.text('EQUIPAR'));
    await advance(tester, 5000);
    await tester.pumpAndSettle();
    for (final part in ['Mochila', 'Forja', 'Treinos', 'Atributos']) {
      await tester.ensureVisible(find.text(part).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(part).first);
      await tester.pumpAndSettle();
      await shot(tester, 'h6-$part');
    }
    expect(find.text('Guerreiro'), findsOneWidget);
    final points = (await ProgressStore().load()).points;
    expect(find.text('$points pontos para distribuir'), findsOneWidget);
    final plus = find.byTooltip('Somar em Força');
    await tester.ensureVisible(find.text('CONFIRMAR'));
    await tester.pumpAndSettle();
    await tester.tap(plus);
    await tester.tap(plus);
    await tester.tap(find.byTooltip('Somar em Foco'));
    await tester.tap(find.byTooltip('Somar em Foco'));
    await tester.pump();
    await tester.tap(find.byTooltip('Tirar de Foco'));
    await tester.pump();
    expect(find.text('${points - 3} pontos para distribuir'), findsOneWidget);
    await tester.pumpAndSettle();
    await shot(tester, 'h5b-pontos');
    // Só vale depois de confirmar.
    expect((await ProgressStore().load()).points, points);
    await tester.tap(find.text('CONFIRMAR'));
    await tester.pumpAndSettle();
    final after = await ProgressStore().load();
    expect(after.spent, {Attribute.strength: 2, Attribute.focus: 1});
    expect(find.text('${points - 3} pontos para distribuir'), findsOneWidget);
    await tester.ensureVisible(find.text('Treinos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treinos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Refazer registro'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await shot(tester, 'h5c-numeros');

    // Voltar leva a Jogar, e o portal continua de onde parou.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.text('CONTINUAR NO ANDAR 3'), findsOneWidget);
  });

  testWidgets('missões: lembretes só ligam com a permissão', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final reminders = _FakeReminders()..permission = false;
    await tester.pumpWidget(PumpArenaApp(reminders: reminders));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MINHAS'));
    await tester.pumpAndSettle();
    expect(find.text('LEMBRETES'), findsOneWidget);
    await shot(tester, 'm7-lembretes');

    // Permissão negada: explica e continua desligado.
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Libere as notificações'), findsOneWidget);
    expect(reminders.plan, isEmpty);
    await shot(tester, 'm7b-sem-permissao');
    ScaffoldMessenger.of(
      tester.element(find.text('LEMBRETES')),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    reminders.permission = true;
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(Switch).at(i));
      await tester.pumpAndSettle();
    }
    await shot(tester, 'm7c-ligados');
    expect(
      {for (final r in reminders.plan) r.title},
      {'Hora do treino', 'Um copo de água', 'Hora de desacelerar'},
    );
    expect((await ProgressStore().load()).routine.reminders.sleep, isTrue);

    // Desligar tira do plano na hora.
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(
      {for (final r in reminders.plan) r.title},
      {'Um copo de água', 'Hora de desacelerar'},
    );
  });

  testWidgets('missões: cumprir o dia abre o baú', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final store = ProgressStore();
    await store.record(
      Workout(
        startedAt: DateTime.now(),
        reps: const {Exercise.pushUp: 14},
        cleared: true,
      ),
    );
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    expect(find.text('10 de 10'), findsOneWidget);

    // A água não passa de 8 e dá para corrigir um toque a mais.
    final water = find.byTooltip('Somar em Beber água');
    for (var i = 0; i < 3; i++) {
      await tester.tap(water);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Tirar de Beber água'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 de 8 copos'), findsOneWidget);
    expect(find.text('Revele seu rank'), findsOneWidget);
    expect(find.text('2 de 6'), findsOneWidget);
    await shot(tester, 'm1-hoje');

    // Tarefa pessoal.
    await tester.ensureVisible(find.text('Nova tarefa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nova tarefa'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Ler 10 páginas ');
    await tester.pumpAndSettle();
    await shot(tester, 'm2-nova-tarefa');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Marcar Ler 10 páginas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Marcar Ler 10 páginas'));
    await tester.pumpAndSettle();
    expect((await store.load()).day(DateTime.now()).tasks, {'Ler 10 páginas'});

    await store.log(
      DateTime.now(),
      (day) => day
          .change(Habit.water, 8)
          .addMeal(
            Meal(at: DateTime.now(), label: 'Frango', protein: 100),
            100,
          ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Marcar Dormir no horário'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Marcar Dormir no horário'));
    await tester.pumpAndSettle();
    expect(find.text('CONTINUAR'), findsOneWidget);
    expect(find.text('+50 de ouro'), findsOneWidget);
    await shot(tester, 'm3-bau');
    await tester.tap(find.text('CONTINUAR'));
    // Era a última missão inicial: o Sistema revela o rank.
    await until(tester, find.text('O SISTEMA AVALIOU VOCÊ'));
    await tester.pumpAndSettle();
    expect(find.text('RANK E'), findsOneWidget);
    await shot(tester, 'r3-revelado');
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.text('Revele seu rank'), findsNothing);
    await tester.ensureVisible(find.text('MISSÕES'));
    await tester.pumpAndSettle();
    expect(find.text('Aberto'), findsOneWidget);
    // Um andar e o baú.
    expect(find.text('60'), findsOneWidget);
    await shot(tester, 'm4-completo');

    await tester.tap(find.text('SEMANA'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 3'), findsOneWidget);
    expect(find.text('1 de 5'), findsOneWidget);
    await shot(tester, 'm5-semana');
    await tester.tap(find.text('MINHAS'));
    await tester.pumpAndSettle();
    await shot(tester, 'm6-minhas');
    await tester.tap(find.byTooltip('Apagar Ler 10 páginas'));
    await tester.pumpAndSettle();
    expect(find.text('Ler 10 páginas'), findsNothing);
  });

  testWidgets('rank sobe com o nível e aparece no perfil', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final store = ProgressStore();
    await store.sawRank(Rank.e);
    final now = DateTime.now();
    for (var i = 14; i > 0; i--) {
      await store.record(
        Workout(
          startedAt: DateTime(now.year, now.month, now.day - i, 9),
          reps: const {Exercise.pushUp: 100},
          cleared: true,
        ),
      );
    }
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await until(tester, find.text('O SISTEMA RECONHECE SUA FORÇA'));
    await tester.pumpAndSettle();
    expect(find.text('RANK D'), findsOneWidget);
    await shot(tester, 'r4-subiu');
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rank D'), findsOneWidget);
    await shot(tester, 'r5-inicio');
    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    expect(find.text('Rank D · C no nível 20'), findsOneWidget);
    await shot(tester, 'r6-cacador');

    // Reabrir o app não repete.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    expect(find.text('RANK D'), findsNothing);
  });

  Future<void> enter(WidgetTester tester, {String code = '123456'}) async {
    await tester.enterText(find.byType(TextField), 'luiz@exemplo.com');
    await tester.pump();
    await tester.tap(find.text('RECEBER CÓDIGO'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), code);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('conta: entra, guarda, liga saúde, sai e apaga', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final accounts = FakeAccounts();
    await tester.pumpWidget(
      PumpArenaApp(reminders: _FakeReminders(), accounts: accounts),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('Treinos'));
    await tester.ensureVisible(find.text('Entrar ou criar conta'));
    await tester.pumpAndSettle();
    await shot(tester, 'c1-cacador');
    await tester.tap(find.text('Entrar ou criar conta'));
    await tester.pumpAndSettle();
    await shot(tester, 'c2-entrar');

    // Sem internet, explica e deixa tentar de novo.
    accounts.error = AccountError.offline;
    await tester.enterText(find.byType(TextField), 'luiz@exemplo.com');
    await tester.pump();
    await tester.tap(find.text('RECEBER CÓDIGO'));
    await tester.pumpAndSettle();
    expect(find.text(AccountError.offline.message), findsOneWidget);
    accounts.error = null;

    await enter(tester, code: '999999');
    expect(find.text(AccountError.code.message), findsOneWidget);
    await shot(tester, 'c3-codigo');
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Progresso guardado'), findsOneWidget);
    expect(accounts.saved!.data.health, isFalse);
    await shot(tester, 'c4-conta');

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(accounts.saved!.data.health, isTrue);

    await tapSeen(tester, find.text('Apagar conta'));
    await shot(tester, 'c5-apagar');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(accounts.saved, isNotNull);

    await tapSeen(tester, find.text('Sair da conta'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('RECEBER CÓDIGO'), findsOneWidget);
    expect(await HunterStore().load(), isNotNull);

    await enter(tester);
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('Apagar conta'));
    await tester.tap(find.text('Apagar conta').last);
    await tester.pumpAndSettle();
    expect(accounts.saved, isNull);
    expect(await HunterStore().load(), isNotNull);
  });

  testWidgets('conta: celular novo recupera e pede o corpo', (tester) async {
    await setScreen(tester, portrait);
    final accounts = FakeAccounts()
      ..saved = (
        revision: 3,
        data: SaveData({
          SaveData.hunterKey: jsonEncode(const Hunter(name: 'Ana').toJson()),
        }, health: false),
      );
    await tester.pumpWidget(
      PumpArenaApp(reminders: _FakeReminders(), accounts: accounts),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, 'c6-abertura');
    await tester.tap(find.text('Já tenho conta'));
    await advance(tester, 600);
    await enter(tester);
    await tester.pumpAndSettle();
    expect(find.text('Falta o seu corpo'), findsOneWidget);
    await shot(tester, 'c7-corpo');
    await tester.tap(find.text('Depois'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ana'), findsOneWidget);
  });

  testWidgets('conta: dois progressos pedem escolha', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final accounts = FakeAccounts()
      ..saved = (
        revision: 3,
        data: SaveData({
          SaveData.hunterKey: jsonEncode(const Hunter(name: 'Ana').toJson()),
          'treinos': ['{}', '{}'],
        }),
      );
    await tester.pumpWidget(
      PumpArenaApp(reminders: _FakeReminders(), accounts: accounts),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('Treinos'));
    await tapSeen(tester, find.text('Entrar ou criar conta'));
    await enter(tester);
    await tester.pumpAndSettle();
    expect(find.text('Luiz · nenhum treino'), findsOneWidget);
    await tester.tap(find.text('Ana · 2 treinos'));
    await tester.pumpAndSettle();
    await shot(tester, 'c8-escolha');
    await tester.tap(find.text('CONTINUAR COM ESTE'));
    await tester.pumpAndSettle();
    expect((await HunterStore().load())!.name, 'Ana');
    // O envio adiado termina antes do fim do teste.
    await tester.pump(Account.delay);
    await tester.pumpAndSettle();
  });

  testWidgets('rotina sem treino guarda XP, e o treino libera', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    final store = ProgressStore();
    await store.sawRank(Rank.d);
    final now = DateTime.now();
    DayLog full(DayLog day) => day
        .change(Habit.water, 8)
        .change(Habit.sleep, 1)
        .addMeal(Meal(at: now, label: 'Frango', protein: 100), 100);
    for (var i = 60; i > 0; i--) {
      await store.log(DateTime(now.year, now.month, now.day - i, 9), full);
    }
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nível 10'), findsOneWidget);
    await shot(tester, 'l1-inicio');
    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    expect(find.textContaining('XP guardados'), findsOneWidget);
    await shot(tester, 'l2-missoes');
    await tester.tap(find.textContaining('XP guardados'));
    await tester.pumpAndSettle();
    expect(find.text('CAVERNA DOS GOBLINS'), findsOneWidget);

    final gain = store.record(
      Workout(startedAt: now, reps: const {Exercise.pushUp: 30}),
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: WorkoutSummaryPage(
          reps: const [
            RepEvent(
              exercise: Exercise.pushUp,
              number: 1,
              minAngle: 70,
              duration: Duration(seconds: 2),
              amplitude: 0.8,
            ),
          ],
          gain: gain,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('foram liberados'), findsOneWidget);
    await shot(tester, 'l3-liberado');
  });

  testWidgets('bônus da classe aparece só no exercício dela', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    Future<void> open(Dungeon dungeon) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: PositionGuidePage(dungeon: dungeon),
        ),
      );
      await advance(tester, 1000);
    }

    const bonus = 'Guerreiro: +5% de dano em flexões';
    await open(Dungeon.cavernaDosGoblins);
    expect(find.text(bonus), findsOneWidget);
    await shot(tester, 'b1-guia');
    await open(Dungeon.covilDoSlime);
    expect(find.text(bonus), findsNothing);
  });

  testWidgets('rank cabe em tela pequena com letra grande', (tester) async {
    await setScreen(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const RankPage(rank: Rank.e),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, 'r7-pequena');
  });

  testWidgets('quadros do rank', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const RankPage(rank: Rank.e),
      ),
    );
    for (var i = 0; i < 48; i++) {
      await advance(tester, 100);
      await shot(tester, 'rank/${'$i'.padLeft(3, '0')}');
    }
  }, skip: _outputDir.isEmpty);

  testWidgets('alimentação: da foto à meta de proteína', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(
      PumpArenaApp(
        reminders: _FakeReminders(),
        openFoodCamera: () => _FakeFoodCamera({Food.chicken, Food.rice}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    await shot(tester, 'f1-missoes');
    await tester.ensureVisible(find.text('Comer 100 g de proteína'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comer 100 g de proteína'));
    await tester.pumpAndSettle();
    await shot(tester, 'f2-alimentacao');

    await tester.tap(find.text('FOTOGRAFAR'));
    await tester.pumpAndSettle();
    await shot(tester, 'f3-foto');
    await tester.tap(find.text('TIRAR FOTO'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mais Frango grelhado'));
    await tester.pumpAndSettle();
    expect(find.text('1,5'), findsOneWidget);
    await shot(tester, 'f4-conferir');
    // 1,5 filé e uma colher de arroz.
    await tester.tap(find.text('SALVAR · 49 G DE PROTEÍNA'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Faltam 51 g'), findsOneWidget);

    // Agora pela lista, até bater a meta.
    await tester.tap(find.text('Lista'));
    await tester.pumpAndSettle();
    expect(find.text('ESCOLHA UM ALIMENTO'), findsOneWidget);
    await tester.tap(find.text('Carne bovina'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mais Carne bovina'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('SALVAR'));
    await tester.pumpAndSettle();
    expect(find.text('META DE PROTEÍNA ATINGIDA'), findsOneWidget);
    await shot(tester, 'f5-meta');
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Missão cumprida'), findsOneWidget);
    await shot(tester, 'f6-cumprida');

    // Apagar desfaz.
    await tester.tap(find.byTooltip('Apagar Carne bovina'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Faltam 51 g'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Menos meta'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menos meta'));
    await tester.pumpAndSettle();
    expect((await ProgressStore().load()).routine.protein, 95);
  });

  testWidgets('alimentação: foto sem resposta e câmera bloqueada', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const MealPage(seen: {}),
      ),
    );
    expect(find.textContaining('Não reconheci'), findsOneWidget);
    await shot(tester, 'f7-nao-reconheceu');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: FoodScanPage(
          camera: _FakeFoodCamera({}, error: CameraError.permissionDenied),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Voltar e escolher na lista'), findsOneWidget);
  });

  testWidgets('alimentação cabe em tela pequena com letra grande', (
    tester,
  ) async {
    await setScreen(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final (name, page) in [
      (
        'f8-pequena-dia',
        FoodPage(
          hunter: const Hunter(name: 'Luiz'),
          initial: const Progress().withDay(
            DateTime.now(),
            const DayLog().addMeal(
              Meal(at: DateTime.now(), label: 'Frango, Arroz', protein: 40),
              100,
            ),
          ),
          openCamera: () => _FakeFoodCamera({}),
          onLog: (_) {},
          onRoutine: (_) {},
        ),
      ),
      ('f9-pequena-refeicao', const MealPage(seen: {Food.groundBeef})),
    ]) {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.darkTheme, home: page),
      );
      await tester.pumpAndSettle();
      await shot(tester, name);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('missões: dia de descanso e hora de dormir', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz', daysPerWeek: 4));
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Missões'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Descansar hoje (3 na semana)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descansar hoje (3 na semana)'));
    await tester.pumpAndSettle();
    expect(find.text('DIA DE DESCANSO'), findsOneWidget);
    // Sem câmera não há ouro.
    expect(find.textContaining('de ouro'), findsNothing);
    await shot(tester, 'm7-descanso');
    await tester.ensureVisible(find.byTooltip('Mudar a hora de dormir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mudar a hora de dormir'));
    await tester.pumpAndSettle();
    await shot(tester, 'm8-hora');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('até 22:30'), findsOneWidget);
    await tester.ensureVisible(find.text('Prefiro treinar hoje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prefiro treinar hoje'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ir treinar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ir treinar'));
    await tester.pumpAndSettle();
    expect(find.text('CAVERNA DOS GOBLINS'), findsOneWidget);
  });

  testWidgets('telas do menu cabem em tela pequena com letra grande', (
    tester,
  ) async {
    await setScreen(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await HunterStore().save(const Hunter(name: 'Maria Aparecida'));
    await ProgressStore().record(
      Workout(startedAt: DateTime.now(), reps: const {Exercise.pushUp: 30}),
    );
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    for (final tab in ['Mercado', 'Caçador', 'Missões', 'Clã', 'Jogar']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      await shot(tester, 'h-pequena-$tab');
    }
    await tapSeen(tester, find.text('RANQUEADA'));
    await shot(tester, 'h-pequena-ranqueada');
    await tapSeen(tester, find.text('Andares'));
    await shot(tester, 'h-pequena-andares');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    await tapSeen(tester, find.text('VENDER'));
    await tapSeen(tester, find.text('Anel da Cripta'));
    await shot(tester, 'h-pequena-anunciar');
    await tapSeen(tester, find.textContaining('Vender já'));
    await tester.tap(find.text('Caçador'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Atributos'));
    await tester.pumpAndSettle();
    await shot(tester, 'h-pequena-pontos');
  });

  testWidgets('apresentação cabe em tela pequena com letra grande', (
    tester,
  ) async {
    await setScreen(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    // Sem animações, tudo fica parado e pronto de imediato.
    await tester.pumpAndSettle();
    await tester.tap(find.text('COMEÇAR'));
    await tester.pumpAndSettle();
    for (var i = 1; i < 5; i++) {
      await shot(tester, 'p-historia-$i');
      await tester.tapAt(const Offset(160, 120));
      await tester.pumpAndSettle();
    }
    await shot(tester, 'p-historia-5');
    // Sem animação, um toque aceita.
    await tester.ensureVisible(find.text('Segure para entrar'));
    await tester.tap(find.text('Segure para entrar'));
    await tester.pumpAndSettle();
    for (final (i, label) in [
      ...List.filled(6, 'CONTINUAR'),
      'REVELAR MINHA CLASSE',
      'CONTINUAR',
      'CONTINUAR',
      'ENTENDI',
    ].indexed) {
      if (find.byType(TextField).evaluate().isNotEmpty) {
        await tester.enterText(find.byType(TextField), 'Ana');
      }
      for (final choice in ['Perder peso', 'Já treino']) {
        if (find.text(choice).evaluate().isEmpty) continue;
        await tester.ensureVisible(find.text(choice));
        await tester.tap(find.text(choice));
      }
      await tester.pumpAndSettle();
      await shot(tester, 'p-passo-$i');
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await shot(tester, 'p-passo-carta');
    await tester.tap(find.text('Conhecer o app antes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ana'), findsOneWidget);
  });

  testWidgets('sem câmera, a leitura do rosto deixa montar à mão', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: FaceScanPage(
          camera: _FakeFaceCamera(error: CameraError.permissionDenied),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Libere a câmera'), findsOneWidget);
    expect(find.text('Montar à mão'), findsOneWidget);
  });

  testWidgets('quadros da apresentação', (tester) async {
    await setScreen(tester, const Size(320, 693));
    await tester.pumpWidget(PumpArenaApp(random: _Draw(0)));
    await tester.pump();
    var frame = 0;
    Future<void> film(int frames) async {
      for (var i = 0; i < frames; i++) {
        await shot(tester, 'intro/${'${frame++}'.padLeft(3, '0')}');
        await tester.pump(const Duration(milliseconds: 90));
        await tester.pump(const Duration(milliseconds: 90));
      }
    }

    await film(6);
    await tester.tap(find.text('COMEÇAR'));
    for (var i = 1; i < 5; i++) {
      await film(23);
      await tester.tapAt(const Offset(160, 250));
      await tester.pump();
      await tester.tapAt(const Offset(160, 250));
    }
    await film(23);
    final press = await tester.startGesture(
      tester.getCenter(find.text('Segure para entrar')),
    );
    await film(12);
    await press.up();
    await film(4);
    await tester.enterText(find.byType(TextField), 'Luiz');
    await tester.pump();
    for (final choice in ['', '', 'Criar rotina', 'Já treino', '', '']) {
      if (choice.isNotEmpty) await tester.tap(find.text(choice));
      await tester.pump();
      await tester.tap(find.text('CONTINUAR'));
      await advance(tester, 400);
    }
    await film(4);
    await tester.tap(find.text('REVELAR MINHA CLASSE'));
    await film(28);
    await tester.ensureVisible(find.text('Sortear de novo · Grátis'));
    await film(5);
    await tester.tap(find.text('Sortear de novo · Grátis'));
    await film(28);
  }, skip: _outputDir.isEmpty);

  testWidgets('abertura, primeiro andar, sair e continuar', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await shot(tester, '1-inicio');

    await tester.tap(find.bySemanticsLabel('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver demonstração sem câmera'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CAVERNA DOS GOBLINS'));
    await loadSprites(tester);
    await advance(tester, 8000);
    await tester.pumpAndSettle();
    expect(find.text('ANDAR 1'), findsOneWidget);
    expect(find.text('ANDAR 5'), findsOneWidget);
    expect(find.textContaining('Goblin '), findsNothing);
    await shot(tester, '2-torre');

    await tester.tap(find.text('ENTRAR NO ANDAR 1'));
    await advance(tester, 1000);
    await tester.tap(find.text('ESTOU PRONTO'));
    await until(tester, find.textContaining('COMBO x5'));
    await tester.tap(find.text('Sair e salvar'));
    await tester.pumpAndSettle();
    expect(find.text('PROGRESSO SALVO'), findsOneWidget);
    expect(find.textContaining('não rende XP'), findsOneWidget);
    expect((await ProgressStore().load()).workouts, isEmpty);
    await shot(tester, '4-salvo');

    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR NO ANDAR 1'));
    // A figura do guia nunca para.
    await advance(tester, 1000);
    await tester.tap(find.text('ESTOU PRONTO'));
    await until(tester, find.text('ANDAR 1 VENCIDO!'), max: 60);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONTINUAR'));
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NO ANDAR 2'), findsOneWidget);
  });

  testWidgets('a ranqueada leva ao duelo com o exercício escolhido', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RANQUEADA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flexão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AGACHAMENTO'));
    await tester.pumpAndSettle();
    expect(find.text('Agachamento'), findsOneWidget);
    await tester.tap(find.text('TREINAR'));
    await tester.pumpAndSettle();
    expect(find.text('AGACHAMENTO'), findsOneWidget);
    expect(find.byType(ModeCard), findsNothing);
    expect(find.text('Duelo online ainda não disponível'), findsOneWidget);
  });

  testWidgets('o troféu abre a classificação do modo escolhido', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(PumpArenaApp(duels: _Tower(_towers())));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.leaderboard_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(SeasonPage), findsOneWidget);
    expect(find.text('CLASSIFICAÇÃO'), findsOneWidget);
  });

  testWidgets('a torre diz por que as runas não aparecem', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await ProgressStore().setTowerGold(450);
    final tower = _Tower(null);
    await tester.pumpWidget(
      PumpArenaApp(
        reminders: _FakeReminders(),
        accounts: FakeAccounts(),
        duels: tower,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('RANQUEADA'));
    await tester.pumpAndSettle();
    // Sem conta: nada de número, nem ouro de outra pessoa.
    expect(find.text('Runas'), findsOneWidget);
    expect((await ProgressStore().load()).towerGold, 0);
    await shot(tester, 'h1f-ranqueada-sem-conta');
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsOneWidget);

    // Ao voltar, já com conta, a torre aparece.
    tower.towers = _towers(pushUp: 40, wait: const Duration(minutes: 70));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('40 runas'), findsOneWidget);
    expect(find.textContaining('Fôlego volta em '), findsOneWidget);

    // Sem internet, continua o que já se sabia.
    tower
      ..towers = null
      ..error = DuelError.offline;
    await tester.tap(find.text('CAMPANHA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RANQUEADA'));
    await tester.pumpAndSettle();
    expect(find.text('40 runas'), findsOneWidget);
    tower.towers = _towers();
    await tester.tap(find.textContaining('Tocar para atualizar'));
    await tester.pumpAndSettle();
    expect(find.text('655 runas'), findsOneWidget);
  });

  testWidgets('cada andar da ranqueada mostra a sua ilha', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Ana'));
    final tower = _Tower(null);
    for (final (i, place) in PortalPlace.values.indexed) {
      tower.towers = _towers(pushUp: i * 200 + 60);
      await tester.pumpWidget(
        PumpArenaApp(
          key: ValueKey(i),
          reminders: _FakeReminders(),
          accounts: FakeAccounts(),
          duels: tower,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('RANQUEADA'));
      await tester.pumpAndSettle();
      expect(find.text('ANDAR ${i + 1}'), findsOneWidget);
      final island = tester.widget<FloatingPortal>(find.byType(FloatingPortal));
      expect(island.place, place);
      if (i > 2) await shot(tester, 'h1g-andar-${i + 1}');
    }
  });

  testWidgets('um toque pula a abertura', (tester) async {
    await setScreen(tester, portrait);
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CAVERNA DOS GOBLINS'));
    await advance(tester, 600);
    await tester.tap(find.text('Toque para pular'));
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NO ANDAR 1'), findsOneWidget);
  });

  testWidgets('torre em andamento, com andar trancado', (tester) async {
    await setScreen(tester, portrait);
    await DungeonProgressStore().save(
      Dungeon.cavernaDosGoblins,
      const DungeonProgress(cleared: 2, defeated: {2: 3}),
    );
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const DungeonPage(dungeon: Dungeon.cavernaDosGoblins),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, '3-torre-andamento');
    await tapSeen(tester, find.text('ANDAR 4'));
    await tester.ensureVisible(find.text('MÚSCULOS TRABALHADOS'));
    await tester.pumpAndSettle();
    await shot(tester, '3-torre-base');
    expect(find.text('CONTINUAR NO ANDAR 3'), findsOneWidget);
    await setScreen(tester, portrait.flipped);
    await tester.pumpAndSettle();
    await shot(tester, '3-torre-deitado');
  });

  testWidgets('dupla: um cai, o outro assume', (tester) async {
    await setScreen(tester, portrait);
    final saved = <int>[];
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.goblinTank, Enemy.goblinAlquimista],
        ],
        rolls: const [0.9, 0],
        onDefeated: saved.add,
      ),
    );
    await advance(tester, 1200);
    await shot(tester, 'b1-andar');
    await until(tester, hurt(30));
    await advance(tester, 300);
    await shot(tester, 'b2-dupla');
    await until(tester, find.text('DERROTADO!'));
    expect(saved, [1]);
    await advance(tester, 500);
    await shot(tester, 'b3-primeiro-cai');
    await until(tester, find.textContaining('/ 16'));
    await advance(tester, 500);
    await shot(tester, 'b4-segundo-assume');
    await until(tester, find.text('VITÓRIA!'));
    expect(saved, [1, 2]);
    await advance(tester, 900);
    await shot(tester, 'd5-xp-subindo');
    await tester.pumpAndSettle();
    expect(find.text('SUBIU DE NÍVEL!'), findsOneWidget);
    final progress = await ProgressStore().load();
    expect(progress.workouts.single.cleared, isTrue);
    expect(find.text('+${progress.xp} XP'), findsOneWidget);
    await shot(tester, 'd6-vitoria');
  });

  testWidgets('trio em cena', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.goblinGuerreiro, Enemy.goblinBerserker, Enemy.goblinArqueiro],
        ],
      ),
    );
    await loadSprites(tester);
    await until(tester, hurt(18));
    await advance(tester, 900);
    await shot(tester, 'b7-trio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('portais: a cripta abre ao conquistar a caverna', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const PortalsPage(),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, 'e1-portais');
    // Os que vêm depois aparecem trancados, e tocar neles não faz nada.
    final list = find.byType(Scrollable).first;
    for (final name in ['TOCA DA MATILHA', 'RUÍNAS DOS GOLENS']) {
      await tester.scrollUntilVisible(find.text(name), 200, scrollable: list);
      await tester.pumpAndSettle();
      await shot(tester, 'e1b-${name.split(' ').first}');
    }
    await tester.scrollUntilVisible(
      find.text('COVIL DO DRAGÃO'),
      200,
      scrollable: list,
    );
    await tester.drag(list, const Offset(0, -600));
    await tester.pumpAndSettle();
    await shot(tester, 'e1b-fim');
    await tester.tap(find.text('COVIL DO DRAGÃO'));
    await tester.pumpAndSettle();
    expect(find.text('PORTAIS'), findsOneWidget);
    await tester.drag(list, const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CRIPTA DOS ESQUELETOS'));
    await tester.pumpAndSettle();
    expect(find.text('PORTAIS'), findsOneWidget);

    await DungeonProgressStore().save(
      Dungeon.cavernaDosGoblins,
      const DungeonProgress(cleared: 5),
    );
    await tester.pumpAndSettle();
    expect(find.text('Portal conquistado'), findsOneWidget);
    await shot(tester, 'e2-portais-abertos');
    await tester.tap(find.text('CRIPTA DOS ESQUELETOS'));
    await advance(tester, 600);
    await loadSprites(tester);
    await tester.tap(find.text('Toque para pular'));
    await tester.pumpAndSettle();
    await shot(tester, 'e3-torre-cripta');
    await tester.tap(find.text('ENTRAR NO ANDAR 1'));
    await advance(tester, 1000);
    expect(find.textContaining('o tronco subir'), findsOneWidget);
    await shot(tester, 'e4-guia-abdominal');
  });

  testWidgets('portal do dia: regra, luta e portal fechado', (tester) async {
    await setScreen(tester, portrait);
    // 23/12/2026: agachamento. A regra sai da data.
    DateTime clock() => DateTime(2026, 12, 23, 14, 20);
    final portal = DailyPortal.of(clock());
    Future<void> open() async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: DailyPortalCard(clock: clock),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.textContaining('Fecha em 9 h'), findsOneWidget);
    for (final enemy in portal.dungeon.floors.single.enemies) {
      expect(find.textContaining(enemy.name), findsNothing);
    }
    await tester.tap(find.byType(DailyPortalCard));
    await tester.pumpAndSettle();
    expect(find.text(portal.rule.description), findsOneWidget);
    await shot(tester, 'p1-portal-do-dia');

    // Sair no meio guarda o que caiu.
    await DailyPortalStore().save(portal, 2);
    await open();
    expect(find.text('2 de ${portal.enemies} derrotados'), findsOneWidget);
    await DailyPortalStore().save(portal, portal.enemies);
    await tester.pumpAndSettle();
    expect(find.text('FECHADO'), findsOneWidget);
    await tester.tap(find.byType(DailyPortalCard));
    await tester.pumpAndSettle();
    expect(find.byType(DailyPortalPage), findsNothing);
    await shot(tester, 'p2-fechado');
  });

  testWidgets('só golpe fundo: a repetição rasa avisa que não deu dano', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    // O dia mais próximo com essa regra.
    var day = DateTime(2026, 12, 23);
    while (DailyPortal.of(day).rule != BattleRule.depth) {
      day = day.add(const Duration(days: 1));
    }
    final portal = DailyPortal.of(day);
    final run = DungeonRun(portal.dungeon, random: Random(1));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: WorkoutPage(
          source: SimulatedPoseSource(exercise: () => run.exercise),
          run: run,
          record: false,
        ),
      ),
    );
    await loadSprites(tester);
    await advance(tester, 1500);
    expect(find.text('SÓ GOLPE FUNDO'), findsOneWidget);
    await shot(tester, 'p3-apresentacao');
    await until(tester, find.textContaining('SEM DANO'));
    await advance(tester, 200);
    await shot(tester, 'p4-sem-dano');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('treino livre deixa escolher o exercício', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const PositionGuidePage(demo: true),
      ),
    );
    await advance(tester, 1000);
    await tester.tap(find.text('ABDOMINAL'));
    await advance(tester, 1000);
    await shot(tester, 'e5-treino-livre');
    expect(find.text('AGACHAMENTO'), findsOneWidget);
    await tester.tap(find.text('ESTOU PRONTO'));
    await until(tester, find.textContaining('BOA AMPLITUDE'));
    await tester.tap(find.text('Encerrar treino'));
    await tester.pumpAndSettle();
    expect(find.text('ABDOMINAIS'), findsOneWidget);
  });

  testWidgets('trio de esqueletos com abdominal', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      dungeonPage(
        scene: 'cripta-esqueletos.webp',
        waves: const [
          [
            Enemy.esqueletoSoldado,
            Enemy.esqueletoMago,
            Enemy.esqueletoArqueiro,
          ],
        ],
      ),
    );
    await loadSprites(tester);
    await advance(tester, 1200);
    expect(find.text('Deite de costas, joelhos dobrados'), findsOneWidget);
    await until(tester, find.textContaining('COMBO x2'));
    await advance(tester, 1000);
    await shot(tester, 'e6-trio-esqueletos');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('Covil: portal, trio com agachamento e Slime Rei', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const PortalsPage(demo: true),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, 'f1-portais');
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const PositionGuidePage(dungeon: Dungeon.covilDoSlime),
      ),
    );
    await advance(tester, 1000);
    expect(find.text('A uns 3 metros de distância'), findsOneWidget);
    await shot(tester, 'f2-guia-agachamento');

    await tester.pumpWidget(
      dungeonPage(
        scene: 'caverna-slimes.webp',
        waves: const [
          [Enemy.slimeEspinhos, Enemy.slimeDuplo, Enemy.slime],
        ],
      ),
    );
    await loadSprites(tester);
    await until(tester, find.textContaining('COMBO x2'));
    await advance(tester, 1200);
    await shot(tester, 'f3-trio-slimes');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    await tester.pumpWidget(
      dungeonPage(
        scene: 'sala-slime-boss.webp',
        waves: const [
          [Enemy.slimeRei],
        ],
        rolls: const [0],
      ),
    );
    await loadSprites(tester);
    await advance(tester, 1200);
    await shot(tester, 'f4-chefe');
    await until(tester, find.text('ABDOMINAL'), max: 60);
    await advance(tester, 700);
    await shot(tester, 'f5-troca');
    await until(tester, find.text('FLEXÃO'), max: 60);
    await until(tester, find.text('VITÓRIA!'), max: 60);
    await tester.pumpAndSettle();
    expect(find.textContaining('AGACHAMENTO'), findsOneWidget);
    await shot(tester, 'f6-vitoria');
  });

  for (final (i, dungeon) in Dungeon.all.skip(3).indexed) {
    testWidgets('${dungeon.name}: abertura, trio e chefe', (tester) async {
      await setScreen(tester, portrait);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          home: DungeonOpeningPage(dungeon: dungeon),
        ),
      );
      await loadSprites(tester);
      // A travessia acaba em 3,4 s; o título vem 2,5 s depois.
      await advance(tester, 4900);
      await shot(tester, 'p${i + 4}-abertura');
      await advance(tester, 1100);
      await shot(tester, 'p${i + 4}-abertura-2');
      await advance(tester, 1600);
      expect(find.text('Toque para pular'), findsOneWidget);
      await shot(tester, 'p${i + 4}-titulo');
      // Termina sozinha, sem ninguém pular.
      for (var i = 0; i < 40; i++) {
        if (find.text('Toque para pular').evaluate().isEmpty) break;
        await advance(tester, 100);
      }
      await tester.pumpAndSettle();
      expect(find.text('ENTRAR NO ANDAR 1'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final [a, b, c, _] = dungeon.floors.first.enemies;
      await tester.pumpWidget(
        dungeonPage(
          scene: dungeon.floors.first.scene,
          waves: [
            [c, b, a],
          ],
        ),
      );
      await loadSprites(tester);
      await until(tester, find.textContaining('COMBO x2'));
      await advance(tester, 1000);
      await shot(tester, 'p${i + 4}-trio');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      await tester.pumpWidget(
        dungeonPage(
          scene: dungeon.floors.last.scene,
          waves: [
            [dungeon.floors.last.enemies.last],
          ],
        ),
      );
      await loadSprites(tester);
      await until(tester, find.textContaining('COMBO x2'));
      await advance(tester, 1000);
      await shot(tester, 'p${i + 4}-chefe');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }

  testWidgets('Necromante pede flexão na metade da vida', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      dungeonPage(
        scene: 'sala-esqueleto-boss.webp',
        waves: const [
          [Enemy.necromante],
        ],
      ),
    );
    await loadSprites(tester);
    await advance(tester, 1200);
    expect(find.textContaining('mude para flexão'), findsOneWidget);
    await shot(tester, 'e7-chefe');
    await until(tester, find.textContaining('COMBO x3'));
    await shot(tester, 'e8-chefe-abdominal');
    await until(tester, find.text('MUDE PARA'), max: 60);
    await advance(tester, 700);
    await shot(tester, 'e9-troca');
    await advance(tester, 6000);
    expect(find.text('MUDE PARA'), findsNothing);
    await advance(tester, 2600);
    await shot(tester, 'e10-chefe-flexao');
    await until(tester, find.text('VITÓRIA!'), max: 90);
    await tester.pumpAndSettle();
    expect(find.textContaining('  ·  8\u00A0ABDOMINAIS'), findsOneWidget);
    await shot(tester, 'e11-vitoria');
  });

  testWidgets('chefe avisa, se cura e volta a apanhar', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.chefeGoblin],
        ],
        isResting: (s) => s >= 7.2 && s < 14.4,
      ),
    );
    await loadSprites(tester);
    await until(tester, find.text('NÃO PARE! 2'));
    await shot(tester, 'd3-aviso');
    await until(tester, find.text('ELE ESTÁ SE CURANDO!'));
    await until(tester, find.textContaining('COMBO x3'));
    expect(find.text('ELE ESTÁ SE CURANDO!'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('parado, o Caçador apanha e cai sem perder o que fez', (
    tester,
  ) async {
    await setScreen(tester, portrait);
    final saved = <int>[];
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.goblinDardo, Enemy.goblinBerserker],
        ],
        isResting: (s) => s >= 12,
        onDefeated: saved.add,
      ),
    );
    await loadSprites(tester);
    await until(tester, find.text('100 / 100'));
    await until(tester, find.text('NÃO PARE! 1'));
    await shot(tester, 'g1-aviso');
    await until(tester, find.text('94 / 100'));
    await advance(tester, 250);
    await shot(tester, 'g2-golpe');
    await until(tester, find.text('28 / 100'), max: 60);
    await advance(tester, 1200);
    await shot(tester, 'g3-vida-baixa');
    await until(tester, find.text('VOCÊ CAIU'), max: 60);
    await advance(tester, 1300);
    await shot(tester, 'g4-queda');
    await until(tester, find.textContaining('1 de 2 inimigos derrotados'));
    await tester.pumpAndSettle();
    expect(saved, [1]);
    final workout = (await ProgressStore().load()).workouts.single;
    expect(workout.cleared, isFalse);
    expect(workout.xp, greaterThan(0));
    await shot(tester, 'g5-resultado');
  });

  testWidgets('quadros do ataque', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.goblinTank, Enemy.goblinArqueiro],
        ],
        isResting: (s) => s >= 7.2 && s < 16.8,
      ),
    );
    await loadSprites(tester);
    await advance(tester, 7000);
    for (var i = 0; i < 130; i++) {
      await advance(tester, 100);
      await shot(tester, 'ataque/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }, skip: _outputDir.isEmpty);

  testWidgets('dungeon com o celular deitado', (tester) async {
    await setScreen(tester, portrait.flipped);
    await tester.pumpWidget(
      dungeonPage(
        aspectRatio: 3 / 2,
        waves: const [
          [Enemy.goblinBerserker, Enemy.goblinArqueiro],
        ],
      ),
    );
    await loadSprites(tester);
    await advance(tester, 1200);
    await shot(tester, 'b5-andar-deitado');
    await until(tester, hurt(22));
    await advance(tester, 300);
    await shot(tester, 'b6-luta-deitado');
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

  testWidgets('quadros da simulação', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(dungeonPage());
    await loadSprites(tester);
    for (var i = 0; i < 110; i++) {
      await advance(tester, 100);
      await shot(tester, 'simulacao/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }, skip: _outputDir.isEmpty);

  testWidgets('quadros da abertura', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await HunterStore().save(const Hunter(name: 'Luiz'));
    await tester.pumpWidget(PumpArenaApp(reminders: _FakeReminders()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CAVERNA DOS GOBLINS'));
    await advance(tester, 400);
    await loadSprites(tester);
    for (var i = 0; find.text('Toque para pular').evaluate().isNotEmpty; i++) {
      await advance(tester, 100);
      await shot(tester, 'abertura/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
  }, skip: _outputDir.isEmpty);

  testWidgets('quadros da caveira', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const DungeonOpeningPage(dungeon: Dungeon.criptaDosEsqueletos),
      ),
    );
    await loadSprites(tester);
    for (var i = 0; find.text('Toque para pular').evaluate().isNotEmpty; i++) {
      await advance(tester, 100);
      await shot(tester, 'caveira/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NO ANDAR 1'), findsOneWidget);
  }, skip: _outputDir.isEmpty);

  testWidgets('quadros do slime', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const DungeonOpeningPage(dungeon: Dungeon.covilDoSlime),
      ),
    );
    await loadSprites(tester);
    for (var i = 0; find.text('Toque para pular').evaluate().isNotEmpty; i++) {
      await advance(tester, 100);
      await shot(tester, 'slime/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
    expect(find.text('ENTRAR NO ANDAR 1'), findsOneWidget);
  }, skip: _outputDir.isEmpty);

  testWidgets('quadros da cripta', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      dungeonPage(
        scene: 'sala-esqueleto-boss.webp',
        waves: const [
          [Enemy.necromante],
        ],
        rolls: const [0.9, 0.9, 0],
      ),
    );
    await loadSprites(tester);
    for (var i = 0; find.text('VITÓRIA!').evaluate().isEmpty; i++) {
      await advance(tester, 150);
      await shot(tester, 'cripta/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
  }, skip: _outputDir.isEmpty);

  testWidgets('quadros do trio', (tester) async {
    await setScreen(tester, portrait);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = portrait;
    await tester.pumpWidget(
      dungeonPage(
        waves: const [
          [Enemy.goblinDardo, Enemy.goblinBatedor, Enemy.goblinArqueiro],
        ],
        rolls: const [0.9, 0.9, 0],
      ),
    );
    await loadSprites(tester);
    for (var i = 0; find.text('VITÓRIA!').evaluate().isEmpty; i++) {
      await advance(tester, 100);
      await shot(tester, 'trio/${'$i'.padLeft(3, '0')}');
    }
    await tester.pumpAndSettle();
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
    expect(find.text('Apareça inteiro na câmera'), findsOneWidget);
  });

  testWidgets('voltar ou minimizar no meio não perde o treino', (tester) async {
    await setScreen(tester, portrait);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: WorkoutPage(source: SimulatedPoseSource()),
      ),
    );
    await advance(tester, 6000);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    final hidden = (await ProgressStore().load()).workouts.single.total;
    expect(hidden, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await advance(tester, 8000);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final saved = await ProgressStore().load();
    expect(saved.workouts.single.total, greaterThan(hidden));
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
