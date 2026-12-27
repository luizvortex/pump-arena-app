import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/core/widgets/image_layers.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/ranked/domain/season.dart';
import 'package:pump_arena/features/ranked/presentation/pages/season_page.dart';

import '../fake_friends.dart';

/// Para salvar as telas em imagem:
/// flutter test --update-goldens --dart-define=SCREENSHOTS=/pasta
/// test/screens/season_test.dart
const _outputDir = String.fromEnvironment('SCREENSHOTS');

class _Seasons implements SeasonGateway {
  _Seasons(this.answer);

  Season? answer;
  DuelError error = DuelError.offline;
  final asked = <Exercise>[];

  @override
  Future<Season> season(Exercise mode) async {
    asked.add(mode);
    return answer ?? (throw DuelFailure(error));
  }
}

const _names = [camila, diego, rafael, myCard, larissa];

Season _season({
  int people = 14,
  int? place = 4,
  int duels = 23,
  int today = 2,
  bool out = false,
  bool started = true,
  SeasonEnd? last,
}) => Season(
  number: 2,
  month: 2,
  startsAt: DateTime.now().add(Duration(hours: started ? -40 : 40)),
  endsAt: DateTime.now().add(const Duration(days: 11, hours: 5, minutes: 9)),
  players: people,
  place: place,
  points: 640,
  duels: duels,
  today: today,
  out: out,
  last: last,
  top: [
    for (var i = 0; i < people; i++)
      SeasonSpot(
        place: i + 1,
        card: i + 1 == place ? myCard : _names[i % 3],
        points: i < 4 ? 1240 - i * 200 : 640 - (i - 3) * 45,
        me: i + 1 == place,
      ),
  ],
);

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<void> open(
    WidgetTester tester,
    SeasonGateway? gateway, {
    Size size = const Size(411, 891),
    double scale = 1,
    VoidCallback? onSignIn,
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: SeasonPage(
          gateway: gateway,
          mode: Exercise.pushUp,
          onSignIn: onSignIn,
        ),
      ),
    );
    await tester.pumpAndSettle();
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

  testWidgets('pódio, meu lugar, prêmios e regras', (t) async {
    final server = _Seasons(
      _season(
        last: const SeasonEnd(month: 1, place: 3, points: 910, gold: 300),
      ),
    );
    await open(t, server);
    expect(find.text('TEMPORADA 2 · FEVEREIRO'), findsOneWidget);
    expect(find.textContaining('Termina em 11 d'), findsOneWidget);
    expect(
      find.text('Neste lugar você ganha 200 de ouro no fim do mês'),
      findsOneWidget,
    );
    await shot(t, 'temporada');
    await t.ensureVisible(find.text('Todos os outros'));
    await t.pumpAndSettle();
    await shot(t, 'temporada_premios');
    await t.ensureVisible(find.text('Como funciona a temporada'));
    await t.tap(find.text('Como funciona a temporada'));
    await t.pumpAndSettle();
    await shot(t, 'temporada_regras');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('AGACHAMENTO'));
    await t.tap(find.text('AGACHAMENTO'));
    await t.pumpAndSettle();
    expect(server.asked, [Exercise.pushUp, Exercise.squat]);
  });

  testWidgets('cada situação tem a sua explicação', (t) async {
    await open(t, _Seasons(_season(people: 2, place: null)));
    expect(find.textContaining('primeiro duelo de flexão'), findsOneWidget);
    await shot(t, 'temporada_vazia');
    await open(t, _Seasons(_season(people: 0, place: null, started: false)));
    expect(find.textContaining('Começa em 1 d'), findsOneWidget);
    expect(find.textContaining('dia 1º'), findsOneWidget);
    await shot(t, 'temporada_antes');
    await open(t, _Seasons(_season(duels: 9)));
    expect(find.textContaining('Falta 1 duelo'), findsOneWidget);
    await open(t, _Seasons(_season(place: null, out: true)));
    expect(find.textContaining('contagens impossíveis'), findsOneWidget);
    await open(t, null);
    expect(find.textContaining('não está ligado'), findsOneWidget);
  });

  testWidgets('sem internet tenta de novo; sem conta leva a entrar', (t) async {
    final server = _Seasons(null);
    await open(t, server);
    server.answer = _season();
    await t.tap(find.text('Tentar de novo'));
    await t.pumpAndSettle();
    expect(find.text('TEMPORADA 2 · FEVEREIRO'), findsOneWidget);

    var asked = false;
    await open(
      t,
      _Seasons(null)..error = DuelError.signedOut,
      onSignIn: () => asked = true,
    );
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    expect(asked, isTrue);
  });

  for (final (size, scale) in const [
    (Size(320, 568), 1.3),
    (Size(360, 640), 2.0),
    (Size(891, 411), 1.0),
  ]) {
    testWidgets('cabe em $size letra $scale', (t) async {
      await open(
        t,
        _Seasons(
          _season(
            duels: 4,
            last: const SeasonEnd(month: 1, place: 61, points: 90, gold: 0),
          ),
        ),
        size: size,
        scale: scale,
      );
      await shot(t, 'temporada_${size.width.toInt()}');
      await t.ensureVisible(find.text('Como funciona a temporada'));
      await t.pumpAndSettle();
    });
  }
}
