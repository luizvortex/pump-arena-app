import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/friends/domain/friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/friend_hall.dart';
import 'package:pump_arena/features/friends/domain/friends.dart';
import 'package:pump_arena/features/friends/domain/room_referee.dart';

import '../../fake_friends.dart';

void main() {
  late FakeFriends server;
  late FriendHall hall;

  setUp(() {
    server = FakeFriends();
    hall = FriendHall(server);
  });
  tearDown(() => hall.dispose());

  test('trocar de conta apaga tudo, até o que ainda ia chegar', () async {
    server.gate = Completer();
    hall.watch(myCard);
    final entering = hall.enter(() => server.joinCode('W4TR9K', myCard));
    server.current = roomOf([myCard, camila]);
    hall.forget();
    server.gate!.complete();
    await entering;
    await pumpEventQueue();
    expect(hall.home, isNull);
    expect(hall.room, isNull);
    expect(hall.busy, isFalse);
  });

  test('uma ação de cada vez', () async {
    server
      ..gate = Completer()
      ..current = roomOf([myCard, camila]);
    final first = hall.enter(() => server.ready(ready: true));
    expect(await hall.enter(() => server.ready(ready: false)), isNull);
    server.gate!.complete();
    await first;
    expect(server.count('ready'), 1);
  });

  test('entrar em uma sala tira o convite dela, e só o dela', () async {
    RoomInvite invite(String room) => RoomInvite(
      room: room,
      size: 2,
      exercise: roomOf([myCard]).exercise,
      from: camila,
    );
    server.news = FriendPulse(invites: [invite('sala'), invite('outra')]);
    hall.wake();
    await pumpEventQueue();
    hall.sleep();
    server.current = roomOf([camila, myCard], me: 1);
    await hall.enter(() => server.joinInvite('sala', myCard));
    expect(hall.pulse.invites.single.room, 'outra');
  });

  group('placar da sala', () {
    final four = roomOf([camila, diego, rafael, myCard], me: 3, round: 2);
    final duel = Duel(
      id: 'sala/2',
      exercise: four.exercise,
      me: const DuelPlayer(myCard),
      rival: const DuelPlayer(camila),
      startsAt: DateTime(2027),
    );

    test('separa o próprio time do outro', () async {
      server.score = (reps) => RoomScore(
        reps: [10, 20, 30, reps],
        left: const [false, true, true, false],
      );
      final score = await RoomReferee(server, four).report(duel, 7);
      expect((score.mine, score.ours, score.theirs), (7, 27, 40));
      expect(score.rivalLeft, isFalse);
      expect(score.team, (
        mate: 20,
        rivalMate: 30,
        mateLeft: true,
        rivalMateLeft: true,
      ));
    });

    test('vitória, derrota e empate são do time', () async {
      Future<DuelOutcome> end(List<int> reps) async {
        server.score = (_) => RoomScore(reps: reps);
        return (await RoomReferee(server, four).finish(duel, 0)).outcome;
      }

      expect(await end([1, 5, 1, 0]), DuelOutcome.win);
      expect(await end([9, 5, 1, 0]), DuelOutcome.loss);
      expect(await end([4, 5, 1, 0]), DuelOutcome.draw);
    });

    test('sala que acabou não fica esperando', () {
      server
        ..score = ((reps) => const RoomScore(reps: [0, 0, 0, 0]))
        ..errors['finish'] = FriendError.noRoom;
      expect(
        RoomReferee(server, four).finish(duel, 0),
        throwsA(isA<DuelFailure>()),
      );
    });
  });
}
