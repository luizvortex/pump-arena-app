import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/friends/data/supabase_friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/friend_gateway.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../fake_friends.dart';

void main() {
  // Respostas de verdade do servidor, tiradas do banco de teste.
  final sample =
      jsonDecode(File('test/fixtures/friends.json').readAsStringSync())
          as Map<String, Object?>;
  final server = DateTime.utc(2027, 1, 5, 12);
  late List<(String, Map<String, Object?>)> calls;
  late Object? Function() reply;
  late DateTime clock;
  late Duration trip;
  late SupabaseFriendGateway gateway;

  setUp(() {
    calls = [];
    clock = server;
    trip = Duration.zero;
    reply = () => sample['room'];
    gateway = SupabaseFriendGateway(
      now: () => clock,
      rpc: (function, params) async {
        calls.add((function, params));
        clock = clock.add(trip);
        return reply();
      },
    );
  });

  test('cada ação chama a função certa, com o que ela espera', () async {
    final card = myCard.toJson();
    await gateway.open(4, Exercise.squat, myCard);
    await gateway.joinCode('W4TR9K', myCard);
    await gateway.joinInvite('sala', myCard);
    await gateway.room();
    await gateway.invite('a');
    await gateway.move(3);
    await gateway.change(exercise: Exercise.sitUp);
    await gateway.change(kick: 2);
    await gateway.ready(ready: true);
    await gateway.seek(seek: true);
    reply = () => null;
    await gateway.answer('a', accept: false);
    await gateway.remove('a', block: true);
    await gateway.decline('sala');
    await gateway.leave();
    // Em texto: compara o que vai na rede, e não os tipos do Dart.
    expect(
      jsonEncode([
        for (final (f, p) in calls) [f, p],
      ]),
      jsonEncode([
        [
          'room_open',
          {'size': 4, 'exercise': 'squat', 'card': card},
        ],
        [
          'room_join',
          {'code': 'W4TR9K', 'invite': null, 'card': card},
        ],
        [
          'room_join',
          {'code': null, 'invite': 'sala', 'card': card},
        ],
        ['room_state', {}],
        [
          'room_invite',
          {'friend': 'a'},
        ],
        [
          'room_move',
          {'seat': 3},
        ],
        [
          'room_rule',
          {'exercise': 'sitUp', 'kick': null},
        ],
        [
          'room_rule',
          {'exercise': null, 'kick': 2},
        ],
        [
          'room_ready',
          {'ready': true},
        ],
        [
          'room_seek',
          {'seek': true},
        ],
        [
          'friend_answer',
          {'id': 'a', 'accept': false},
        ],
        [
          'friend_remove',
          {'id': 'a', 'block': true},
        ],
        [
          'room_decline',
          {'invite': 'sala'},
        ],
        ['room_leave', {}],
      ]),
    );
  });

  test('lê a lista, o pulso e o pedido', () async {
    reply = () => sample['home'];
    final home = await gateway.home(myCard);
    expect(home.code, hasLength(6));
    expect(home.received.single.card.name, 'Camila');
    reply = () => sample['pulse'];
    final pulse = await gateway.pulse();
    expect((pulse.requests, pulse.online), (0, 1));
    expect(pulse.invites.single.size, 2);
    expect(pulse.invites.single.exercise, Exercise.squat);
    reply = () => {'now': '2027-01-05T12:00:00+00:00', 'accepted': true};
    expect(await gateway.add('W4TR9K', myCard), isTrue);
    expect(calls.last.$2, {'code': 'W4TR9K', 'card': myCard.toJson()});
  });

  test('lê a sala e monta a partida do lado de quem joga', () async {
    final room = (await gateway.room())!;
    expect(room.me.card.name, 'Camila');
    expect(room.round, 1);
    final duel = room.duel!;
    expect(duel.rival.card.name, 'Luiz');
    expect(duel.exercise, Exercise.squat);
    expect(duel.friendly, isTrue);
    expect(duel.teams, isFalse);
    expect(duel.startsAt.toUtc(), server.add(const Duration(seconds: 10)));
  });

  test('acerta o relógio pela resposta mais rápida', () async {
    // Este celular está 5 minutos adiantado.
    clock = server.add(const Duration(minutes: 5));
    trip = const Duration(seconds: 4);
    await gateway.room();
    clock = server.add(const Duration(minutes: 5));
    trip = const Duration(milliseconds: 200);
    final fast = (await gateway.room())!;
    final expected = server
        .add(const Duration(minutes: 5, seconds: 10))
        .add(const Duration(milliseconds: 100));
    expect(fast.startsAt!.toUtc(), expected);
    // Uma lenta depois não estraga.
    trip = const Duration(seconds: 6);
    expect((await gateway.room())!.startsAt!.toUtc(), expected);
  });

  test('fora de sala não há sala', () async {
    reply = () => {'now': '2027-01-05T12:00:00+00:00', 'room': null};
    expect(await gateway.room(), isNull);
  });

  test('lê o placar no meio e no fim', () async {
    reply = () => sample['report'];
    final half = await gateway.report('sala', 1, 12);
    expect(calls.last.$2, {'id': 'sala', 'round': 1, 'reps': 12});
    expect(half.settled, isFalse);
    expect(half.reps, [0, 12]);
    reply = () => sample['finish'];
    final end = await gateway.finish('sala', 1, 18);
    expect(end.settled, isTrue);
    expect(end.reps, [18, 20]);
    expect(end.winner, 1);
  });

  test('traduz as falhas', () async {
    Future<FriendError> failing(Object error) async {
      reply = () => throw error;
      try {
        await gateway.room();
      } on FriendFailure catch (failure) {
        return failure.error;
      }
      fail('devia falhar');
    }

    PostgrestException refused(String message) =>
        PostgrestException(message: message, code: 'PF001');
    expect(await failing(refused('room_full')), FriendError.roomFull);
    expect(await failing(refused('no_room')), FriendError.noRoom);
    expect(await failing(refused('nova regra')), FriendError.unknown);
    expect(
      await failing(const PostgrestException(message: 'x', code: '42501')),
      FriendError.signedOut,
    );
    expect(await failing(const SocketException('x')), FriendError.offline);
    // Todo motivo que o servidor sabe dar tem uma frase no app.
    final sql = File(
      'supabase/migrations/20261227120000_amigos.sql',
    ).readAsStringSync();
    final codes = RegExp(
      r"friend_refuse\('(\w+)'\)",
    ).allMatches(sql).map((m) => m[1]!).toSet();
    expect(codes, isNotEmpty);
    for (final code in codes) {
      expect(await failing(refused(code)), isNot(FriendError.unknown));
    }
  });
}
