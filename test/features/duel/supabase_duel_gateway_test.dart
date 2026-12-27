import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/duel/data/supabase_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef Call = ({String function, Map<String, Object?> params});

/// Servidor de mentira: cada função responde o que o teste mandar.
class FakeServer {
  final calls = <Call>[];
  final answers = <String, FutureOr<Object?> Function()>{};

  Future<Object?> rpc(String function, Map<String, Object?> params) async {
    calls.add((function: function, params: params));
    return answers[function]!();
  }

  int count(String function) =>
      calls.where((call) => call.function == function).length;
}

const card = DuelCard(
  name: 'Ana',
  avatar: Avatar(skin: 5),
  hunterClass: HunterClass.monk,
);
const offline = SocketException('sem rede');
final serverNow = DateTime.utc(2027, 1, 1, 12);

Map<String, Object?> waiting() => {
  'now': serverNow.toIso8601String(),
  'duel': null,
};

Map<String, Object?> matched({String id = 'd1'}) => {
  'now': serverNow.toIso8601String(),
  'duel': {
    'id': id,
    'exercise': 'squat',
    'starts_at': '2027-01-01T12:00:06.000000+00:00',
    'me': {'card': card.toJson(), 'rating': 1010},
    'rival': {
      'card': {'name': 'Bia', 'avatar': <String, Object?>{}, 'class': ''},
      'rating': 990,
    },
  },
};

Map<String, Object?> pending() => {
  'now': serverNow.toIso8601String(),
  'mine': 20,
  'rival': 10,
  'rival_left': false,
  'settled': false,
};

Map<String, Object?> settled() => {
  ...pending(),
  'rival': 25,
  'rival_left': true,
  'settled': true,
  'outcome': 'loss',
  'rating': 984,
  'change': -16,
  'runes': -20,
  'stage': null,
  'ranked': tower,
  'breath': {'left': 3, 'full_in': 1500},
};

const tower = <String, Object?>{
  'runes': 625,
  'best': 650,
  'wins': 3,
  'losses': 1,
  'draws': 2,
  'gold': 450,
};

Matcher failure(DuelError error) =>
    isA<DuelFailure>().having((f) => f.error, 'error', error);

void main() {
  late FakeServer server;
  setUp(() {
    server = FakeServer()..answers['duel_leave'] = () => {'now': ''};
  });

  final duel = Duel(
    id: 'd1',
    exercise: Exercise.squat,
    me: const DuelPlayer(card),
    rival: const DuelPlayer(card),
    startsAt: serverNow,
  );

  // testWidgets só pelo relógio de mentira.
  void check(
    String name,
    Future<void> Function(WidgetTester tester, SupabaseDuelGateway gateway)
    body,
  ) => testWidgets(
    name,
    (tester) => body(
      tester,
      SupabaseDuelGateway(rpc: server.rpc, now: tester.binding.clock.now),
    ),
  );

  check('lê o histórico', (tester, gateway) async {
    server.answers['duel_record'] = () => {
      'now': '',
      'breath': {'left': 3, 'full_in': 1500},
      'modes': {
        'pushUp': tower,
        'sitUp': {...tower, 'runes': 0, 'gold': 50},
        'squat': {...tower, 'gold': 0},
      },
      'season_gold': 300,
    };
    final record = await gateway.record();
    expect(gateway.training, isFalse);
    final pushUp = record[Exercise.pushUp];
    expect((pushUp.runes, pushUp.wins), (625, 3));
    expect(record[Exercise.sitUp].runes, 0);
    expect(record.gold, 800);
    // Servidor antigo, sem temporadas.
    server.answers['duel_record'] = () => {
      'breath': {'left': 5, 'full_in': 0},
      'modes': {'pushUp': tower, 'sitUp': tower, 'squat': tower},
    };
    expect((await gateway.record()).seasonGold, 0);
    final now = tester.binding.clock.now();
    expect(record.breath.left(now), 3);
    expect(record.breath.next(now), const Duration(minutes: 10));
  });

  check('lê a classificação de verdade do servidor', (tester, gateway) async {
    server.answers['season'] = () =>
        jsonDecode(File('test/fixtures/season.json').readAsStringSync())
            as Map<String, Object?>;
    final season = await gateway.season(Exercise.squat);
    expect((season.number, season.month, season.players), (1, 1, 8));
    expect(season.top.first.points, 130);
    expect(season.top.first.me, isTrue);
    expect((season.place, season.points, season.today), (1, 130, 1));
    expect(season.last, isNull);
    final now = tester.binding.clock.now();
    expect(season.startsAt, now);
    expect(season.endsAt.isAfter(now), isTrue);
  });

  check('pergunta até achar rival', (tester, gateway) async {
    server.answers['duel_find'] = waiting;
    Duel? found;
    unawaited(gateway.find(Exercise.squat, card).then((d) => found = d));
    await tester.pump();
    await tester.pump(SupabaseDuelGateway.poll);
    expect(server.count('duel_find'), 2);
    expect(found, isNull);

    server.answers['duel_find'] = matched;
    await tester.pump(SupabaseDuelGateway.poll);
    expect(server.calls.last.params, {
      'exercise': 'squat',
      'card': card.toJson(),
    });
    expect(found!.id, 'd1');
    expect(found!.exercise, Exercise.squat);
    expect(found!.training, isFalse);
    expect(found!.me.card.name, 'Ana');
    expect(found!.me.card.avatar, card.avatar);
    expect(found!.me.card.hunterClass, HunterClass.monk);
    expect(found!.rival.card.name, 'Bia');

    // Já achou: para de perguntar, e sair da tela não desiste do duelo.
    await gateway.leave();
    await tester.pump(const Duration(seconds: 5));
    expect(server.count('duel_find'), 3);
    expect(server.count('duel_leave'), 0);
  });

  check('acerta o relógio pela metade da ida e volta', (tester, gateway) async {
    final begin = tester.binding.clock.now();
    var delay = const Duration(milliseconds: 200);
    server.answers['duel_find'] = () async {
      final arrived = tester.binding.clock.now().difference(begin) + delay ~/ 2;
      final reply = delay.inSeconds == 3 ? matched() : waiting();
      reply['now'] = serverNow.add(arrived).toIso8601String();
      await Future<void>.delayed(delay);
      return reply;
    };
    Duel? found;
    unawaited(gateway.find(Exercise.squat, card).then((d) => found = d));
    await tester.pump();
    await tester.pump(delay);
    // Servidor em 12:00:00 quando a procura começou: começa 6 s depois disso,
    // no relógio daqui, seja qual for a diferença.
    delay = const Duration(seconds: 3);
    await tester.pump(SupabaseDuelGateway.poll);
    await tester.pump(delay);
    expect(found!.startsAt, begin.add(const Duration(seconds: 6)).toLocal());
    expect(found!.startsAt.isUtc, isFalse);
  });

  check('prefere a medida da resposta mais rápida', (tester, gateway) async {
    final begin = tester.binding.clock.now();
    server.answers['duel_find'] = waiting; // Instantânea: medida exata.
    Duel? found;
    unawaited(gateway.find(Exercise.squat, card).then((d) => found = d));
    await tester.pump();
    server.answers['duel_find'] = () async {
      await Future<void>.delayed(const Duration(seconds: 4));
      return matched(); // "now" atrasado: sozinha, erraria por segundos.
    };
    await tester.pump(SupabaseDuelGateway.poll);
    await tester.pump(const Duration(seconds: 4));
    expect(
      found!.startsAt.isAtSameMomentAs(begin.add(const Duration(seconds: 6))),
      isTrue,
    );
  });

  check('sair termina a procura e avisa o servidor', (tester, gateway) async {
    server.answers['duel_find'] = waiting;
    final found = gateway.find(Exercise.squat, card);
    await tester.pump();
    await gateway.leave();
    expect(await found, isNull);
    expect(server.calls.map((c) => c.function), ['duel_find', 'duel_leave']);
    await tester.pump(const Duration(seconds: 5));
    expect(server.count('duel_find'), 1);
  });

  check('pergunta presa que chega depois da saída não volta à fila', (
    tester,
    gateway,
  ) async {
    final stuck = Completer<Object?>();
    server.answers['duel_find'] = () => stuck.future;
    unawaited(gateway.find(Exercise.squat, card));
    await tester.pump();
    await tester.pump(SupabaseDuelGateway.timeout);
    await gateway.leave();
    expect(server.count('duel_leave'), 1);
    stuck.complete(waiting());
    await tester.pump();
    expect(server.count('duel_leave'), 2);
  });

  check('pergunta presa que chega durante a procura não sai da fila', (
    tester,
    gateway,
  ) async {
    final stuck = Completer<Object?>();
    server.answers['duel_find'] = () => stuck.future;
    unawaited(gateway.find(Exercise.squat, card));
    await tester.pump();
    server.answers['duel_find'] = waiting;
    await tester.pump(SupabaseDuelGateway.timeout);
    stuck.complete(waiting());
    await tester.pump();
    expect(server.count('duel_leave'), 0);
    await gateway.leave();
  });

  check('sair no instante do combinado', (tester, gateway) async {
    final reply = Completer<Object?>();
    server.answers['duel_find'] = () => reply.future;
    var ended = false;
    Duel? found;
    unawaited(
      gateway.find(Exercise.squat, card).then((d) {
        ended = true;
        found = d;
      }),
    );
    await tester.pump();
    final left = gateway.leave();
    await tester.pump();
    // A tela não espera a rede, mas a saída só vai depois da resposta.
    expect(ended, isTrue);
    expect(server.count('duel_leave'), 0);

    // Procurar de novo espera a saída anterior.
    final again = gateway.find(Exercise.pushUp, card);
    await tester.pump();
    expect(server.count('duel_find'), 1);
    server.answers['duel_find'] = () => matched(id: 'd2');
    reply.complete(matched());
    await left;
    expect((await again)!.id, 'd2');
    expect(found, isNull);
    expect(server.calls.map((c) => c.function), [
      'duel_find',
      'duel_leave',
      'duel_find',
    ]);
  });

  check('sair sem conexão não falha', (tester, gateway) async {
    server.answers['duel_find'] = waiting;
    server.answers['duel_leave'] = () => throw offline;
    final found = gateway.find(Exercise.squat, card);
    await tester.pump();
    await gateway.leave();
    expect(await found, isNull);
  });

  check('procura insiste em falha passageira', (tester, gateway) async {
    server.answers['duel_find'] = () => throw offline;
    Duel? found;
    unawaited(gateway.find(Exercise.squat, card).then((d) => found = d));
    await tester.pump();
    await tester.pump(SupabaseDuelGateway.poll);
    server.answers['duel_find'] = () =>
        throw const PostgrestException(message: 'travou', code: '40P01');
    await tester.pump(SupabaseDuelGateway.poll);
    server.answers['duel_find'] = matched;
    await tester.pump(SupabaseDuelGateway.poll);
    expect(found!.id, 'd1');
  });

  check('procura desiste sem conexão', (tester, gateway) async {
    // Nunca responde: conta como sem internet.
    server.answers['duel_find'] = () => Completer<Object?>().future;
    Object? error;
    unawaited(
      gateway.find(Exercise.squat, card).then<void>((_) {}).catchError((
        Object e,
      ) {
        error = e;
      }),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(error, isNull);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(error, failure(DuelError.offline));
  });

  check('erro definitivo não insiste', (tester, gateway) async {
    server.answers['duel_find'] = () =>
        throw const PostgrestException(message: 'sem conta', code: '42501');
    await expectLater(
      gateway.find(Exercise.squat, card),
      throwsA(failure(DuelError.signedOut)),
    );
    expect(server.count('duel_find'), 1);
  });

  check('informa e recebe o placar', (tester, gateway) async {
    server.answers['duel_report'] = pending;
    final score = await gateway.report(duel, 20);
    expect(server.calls.single.params, {'id': 'd1', 'reps': 20});
    expect((score.mine, score.rival, score.rivalLeft), (20, 10, false));
  });

  check('traduz as falhas', (tester, gateway) async {
    final cases = <Object, DuelError>{
      offline: DuelError.offline,
      TimeoutException('demorou'): DuelError.offline,
      Exception('ClientException: Connection closed'): DuelError.offline,
      const PostgrestException(message: '', code: '503'): DuelError.offline,
      const PostgrestException(message: '', code: 'PGRST303'):
          DuelError.signedOut,
      const AuthException('sessão'): DuelError.signedOut,
      const DuelFailure(DuelError.signedOut): DuelError.signedOut,
      const PostgrestException(message: '', code: 'P0002'): DuelError.unknown,
      const PostgrestException(message: '', code: 'PA001'):
          DuelError.breathless,
      StateError('?'): DuelError.unknown,
    };
    for (final MapEntry(key: thrown, value: error) in cases.entries) {
      server.answers['duel_report'] = () => throw thrown;
      await expectLater(
        gateway.report(duel, 1),
        throwsA(failure(error)),
        reason: '$thrown',
      );
    }
    server.answers['duel_report'] = () => 'resposta estranha';
    await expectLater(
      gateway.report(duel, 1),
      throwsA(failure(DuelError.unknown)),
    );
  });

  testWidgets('sem conta iniciada pede para entrar', (tester) async {
    await expectLater(
      SupabaseDuelGateway().record(),
      throwsA(failure(DuelError.signedOut)),
    );
  });

  check('espera o rival terminar', (tester, gateway) async {
    server.answers['duel_finish'] = pending;
    DuelResult? result;
    unawaited(gateway.finish(duel, 20).then((r) => result = r));
    await tester.pump();
    server.answers['duel_finish'] = () => throw offline;
    await tester.pump(SupabaseDuelGateway.poll);
    expect(result, isNull);
    server.answers['duel_finish'] = settled;
    await tester.pump(SupabaseDuelGateway.poll);
    expect(server.calls.last.params, {'id': 'd1', 'reps': 20});
    expect(result!.outcome, DuelOutcome.loss);
    expect((result!.ranked!.runes, result!.change), (625, -20));
    expect(result!.stage, isNull);
    expect((result!.score.mine, result!.score.rival), (20, 25));
    expect(result!.score.rivalLeft, isTrue);
  });

  check('diz a etapa alcançada', (tester, gateway) async {
    server.answers['duel_finish'] = () => {...settled(), 'stage': 5};
    final result = await gateway.finish(duel, 20);
    expect(result.stage, Ranked.stages[4]);
  });

  check('final desiste sem conexão', (tester, gateway) async {
    server.answers['duel_finish'] = () => throw offline;
    Object? error;
    unawaited(
      gateway.finish(duel, 20).then<void>((_) {}).catchError((Object e) {
        error = e;
      }),
    );
    for (var i = 0; i < 28; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(error, isNull);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(error, failure(DuelError.offline));
  });
}
