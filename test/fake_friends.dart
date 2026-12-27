import 'dart:async';

import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/friends/domain/friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/friends.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';

const myCard = DuelCard(
  name: 'Luiz',
  avatar: Avatar(hair: HairStyle.undercut, outfit: Outfit.jacket),
);
const camila = DuelCard(
  name: 'Camila',
  hunterClass: HunterClass.monk,
  avatar: Avatar(
    body: BodyType.female,
    hair: HairStyle.ponytail,
    hairColor: 3,
    skin: 2,
    outfit: Outfit.tank,
    mouth: MouthStyle.smile,
  ),
);
const diego = DuelCard(
  name: 'Diego',
  avatar: Avatar(
    hair: HairStyle.afro,
    skin: 5,
    beard: Beard.goatee,
    outfit: Outfit.hoodie,
  ),
);
const rafael = DuelCard(
  name: 'Rafael',
  avatar: Avatar(
    hair: HairStyle.spiky,
    hairColor: 2,
    skin: 1,
    outfit: Outfit.cloak,
    extra: Extra.scar,
  ),
);
const larissa = DuelCard(
  name: 'Larissa',
  avatar: Avatar(
    body: BodyType.female,
    hair: HairStyle.braid,
    hairColor: 1,
    skin: 3,
    outfit: Outfit.armor,
  ),
);

const someFriends = Friends(
  code: 'K7PX4M',
  friends: [
    Friend(id: 'camila', card: camila, online: true),
    Friend(id: 'diego', card: diego, online: true),
    Friend(id: 'rafael', card: rafael, online: true, playing: true),
    Friend(
      id: 'marina',
      card: DuelCard(name: 'Marina'),
    ),
  ],
  received: [Friend(id: 'larissa', card: larissa)],
);

/// Servidor de amigos de mentira: anota o que recebeu e responde o que o
/// teste deixou pronto.
class FakeFriends implements FriendGateway {
  Friends list = someFriends;
  FriendPulse news = const FriendPulse(requests: 1, online: 2);
  Room? current;

  /// Falha em toda chamada enquanto não for nulo.
  FriendError? error;

  /// Falha só nestas, pelo nome.
  final errors = <String, FriendError>{};

  /// Se houver, as respostas esperam por ele.
  Completer<void>? gate;
  RoomScore Function(int reps)? score;
  final calls = <String>[];
  bool accepted = false;

  int count(String name) =>
      calls.where((c) => c == name || c.startsWith('$name ')).length;

  Future<void> _do(String name, [Object? detail]) async {
    calls.add(detail == null ? name : '$name $detail');
    await gate?.future;
    if (error ?? errors[name] case final error?) throw FriendFailure(error);
  }

  Future<Room> _room(String name, [Object? detail, Room? next]) async {
    await _do(name, detail);
    if (next != null) current = next;
    return current ?? (throw const FriendFailure(FriendError.noRoom));
  }

  @override
  Future<Friends> home(DuelCard card) async {
    await _do('home');
    return list;
  }

  @override
  Future<FriendPulse> pulse() async {
    await _do('pulse');
    return news;
  }

  @override
  Future<bool> add(String code, DuelCard card) async {
    await _do('add', code);
    return accepted;
  }

  @override
  Future<void> answer(String request, {required bool accept}) =>
      _do('answer', '$request $accept');

  @override
  Future<void> remove(String friend, {bool block = false}) =>
      _do('remove', '$friend $block');

  @override
  Future<Room> open(int size, Exercise exercise, DuelCard card) => _room(
    'open',
    '$size ${exercise.name}',
    roomOf([myCard], size: size, exercise: exercise),
  );

  @override
  Future<Room> joinCode(String code, DuelCard card) => _room('joinCode', code);

  @override
  Future<Room> joinInvite(String room, DuelCard card) =>
      _room('joinInvite', room);

  @override
  Future<void> decline(String room) => _do('decline', room);

  @override
  Future<Room?> room() async {
    await _do('room');
    return current;
  }

  @override
  Future<void> leave() async {
    await _do('leave');
    current = null;
  }

  @override
  Future<Room> invite(String friend) => _room('invite', friend);

  @override
  Future<Room> move(int seat) => _room('move', seat);

  @override
  Future<Room> change({Exercise? exercise, int? kick}) =>
      _room('change', '${exercise?.name} $kick');

  @override
  Future<Room> ready({required bool ready}) => _room('ready', ready);

  @override
  Future<Room> seek({required bool seek}) => _room('seek', seek);

  @override
  Future<RoomScore> report(String room, int round, int reps) async {
    await _do('report', '$round $reps');
    return score!(reps);
  }

  @override
  Future<RoomScore> finish(String room, int round, int reps) async {
    await _do('finish', '$round $reps');
    final now = score!(reps);
    return RoomScore(
      reps: now.reps,
      left: now.left,
      settled: true,
      winner: _winner(now.reps),
    );
  }

  static int? _winner(List<int> reps) {
    final sums = [0, 0];
    for (final (i, r) in reps.indexed) {
      sums[i % 2] += r;
    }
    return sums[0] == sums[1]
        ? null
        : sums[0] > sums[1]
        ? 0
        : 1;
  }
}

/// Uma sala com estas pessoas, pela ordem dos lugares; nulo é lugar vazio.
Room roomOf(
  List<DuelCard?> people, {
  int? size,
  int me = 0,
  int host = 0,
  Exercise exercise = Exercise.pushUp,
  Set<int> ready = const {},
  Set<int> away = const {},
  Set<String> invited = const {},
  int round = 0,
  DateTime? startsAt,
  bool seeking = false,
  String id = 'sala',
}) => Room(
  id: id,
  seeking: seeking,
  code: 'W4TR9K',
  size: size ?? people.length,
  exercise: exercise,
  round: round,
  startsAt: startsAt,
  invited: invited,
  seats: [
    for (final (i, card) in people.indexed)
      if (card != null)
        RoomSeat(
          seat: i,
          card: card,
          me: i == me,
          host: i == host,
          ready: ready.contains(i),
          away: away.contains(i),
        ),
  ],
);
