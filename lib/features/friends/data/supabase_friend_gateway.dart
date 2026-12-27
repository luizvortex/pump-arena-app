import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../duel/data/supabase_duel_gateway.dart';
import '../../duel/domain/duel.dart';
import '../../duel/domain/duel_gateway.dart';
import '../../pose/domain/exercise.dart';
import '../domain/friend_gateway.dart';
import '../domain/friends.dart';
import '../domain/invite_alerts.dart';

/// Amigos e salas no Supabase. As regras ficam em supabase/migrations.
class SupabaseFriendGateway implements FriendGateway {
  SupabaseFriendGateway({
    DuelRpc rpc = SupabaseDuelGateway.supabase,
    DateTime Function()? now,
    InviteAlerts? alerts,
  }) : _rpc = rpc,
       _alerts = alerts,
       _now = now ?? DateTime.now;

  final DuelRpc _rpc;
  final DateTime Function() _now;

  /// Nulo enquanto não há avisos com o app fechado.
  final InviteAlerts? _alerts;

  // Quanto o servidor está adiantado, pela resposta mais rápida desta sala.
  String? _timed;
  Duration? _trip;
  Duration _ahead = Duration.zero;

  @override
  Future<Friends> home(DuelCard card) async {
    final home = await _ask('friend_home', {
      'card': card.toJson(),
    }, (reply) => Friends.fromJson(reply! as Map<String, Object?>));
    // Só quem abre a lista de amigos é perguntado sobre os avisos.
    if (_alerts case final alerts?) unawaited(alerts.join());
    return home;
  }

  @override
  Future<FriendPulse> pulse() => _ask(
    'friend_pulse',
    const {},
    (reply) => FriendPulse.fromJson(reply! as Map<String, Object?>),
  );

  @override
  Future<bool> add(String code, DuelCard card) => _ask('friend_add', {
    'code': code,
    'card': card.toJson(),
  }, (reply) => (reply! as Map<String, Object?>)['accepted'] == true);

  @override
  Future<void> answer(String request, {required bool accept}) =>
      _ask('friend_answer', {'id': request, 'accept': accept}, (_) {});

  @override
  Future<void> remove(String friend, {bool block = false}) =>
      _ask('friend_remove', {'id': friend, 'block': block}, (_) {});

  @override
  Future<Room> open(int size, Exercise exercise, DuelCard card) => _inside(
    'room_open',
    {'size': size, 'exercise': exercise.name, 'card': card.toJson()},
  );

  @override
  Future<Room> joinCode(String code, DuelCard card) => _inside('room_join', {
    'code': code,
    'invite': null,
    'card': card.toJson(),
  });

  @override
  Future<Room> joinInvite(String room, DuelCard card) => _inside('room_join', {
    'code': null,
    'invite': room,
    'card': card.toJson(),
  });

  @override
  Future<void> decline(String room) =>
      _ask('room_decline', {'invite': room}, (_) {});

  @override
  Future<Room?> room() => _askRoom('room_state', const {}, (room) => room);

  @override
  Future<void> leave() => _ask('room_leave', const {}, (_) {});

  @override
  Future<Room> invite(String friend) async {
    final room = await _inside('room_invite', {'friend': friend});
    if (_alerts case final alerts?) unawaited(alerts.send());
    return room;
  }

  @override
  Future<Room> move(int seat) => _inside('room_move', {'seat': seat});

  @override
  Future<Room> change({Exercise? exercise, int? kick}) =>
      _inside('room_rule', {'exercise': exercise?.name, 'kick': kick});

  @override
  Future<Room> ready({required bool ready}) =>
      _inside('room_ready', {'ready': ready});

  @override
  Future<Room> seek({required bool seek}) =>
      _inside('room_seek', {'seek': seek});

  @override
  Future<RoomScore> report(String room, int round, int reps) =>
      _count('room_report', room, round, reps);

  @override
  Future<RoomScore> finish(String room, int round, int reps) =>
      _count('room_finish', room, round, reps);

  Future<RoomScore> _count(String function, String room, int round, int reps) =>
      _ask(function, {
        'id': room,
        'round': round,
        'reps': reps,
      }, (reply) => RoomScore.fromJson(reply! as Map<String, Object?>));

  Future<Room> _inside(String function, Map<String, Object?> params) =>
      _askRoom(function, params, (room) => room!);

  Future<T> _askRoom<T>(
    String function,
    Map<String, Object?> params,
    T Function(Room? room) read,
  ) {
    final sent = _now();
    return _ask(function, params, (reply) {
      final answer = reply! as Map<String, Object?>;
      final room = answer['room'];
      if (room is! Map<String, Object?>) return read(null);
      if (_timed != room['id']) {
        _timed = room['id']! as String;
        _trip = null;
      }
      // Supõe que o servidor respondeu no meio do caminho: a ida e volta mais
      // rápida é a que erra menos.
      final trip = _now().difference(sent);
      if (_trip == null || trip < _trip!) {
        _trip = trip;
        _ahead = DateTime.parse(
          answer['now']! as String,
        ).difference(sent.add(trip ~/ 2));
      }
      return read(Room.fromJson(room, (at) => at.subtract(_ahead).toLocal()));
    });
  }

  Future<T> _ask<T>(
    String function,
    Map<String, Object?> params,
    T Function(Object? reply) read,
  ) async {
    try {
      return read(
        await _rpc(function, params).timeout(SupabaseDuelGateway.timeout),
      );
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(FriendFailure(_errorOf(error)), stack);
    }
  }

  static FriendError _errorOf(Object error) => switch (error) {
    PostgrestException(code: 'PF001', :final message) => switch (message) {
      'not_found' => FriendError.notFound,
      'self' => FriendError.self,
      'already' => FriendError.already,
      'waiting' => FriendError.waiting,
      'full' => FriendError.full,
      'other_full' => FriendError.otherFull,
      'too_many' => FriendError.tooMany,
      'no_room' => FriendError.noRoom,
      'room_full' => FriendError.roomFull,
      'playing' => FriendError.playing,
      'taken' => FriendError.taken,
      'forbidden' => FriendError.forbidden,
      _ => FriendError.unknown,
    },
    // Conta e rede falham do mesmo jeito que nos duelos.
    _ => switch (SupabaseDuelGateway.errorOf(error)) {
      DuelError.offline => FriendError.offline,
      DuelError.signedOut => FriendError.signedOut,
      _ => FriendError.unknown,
    },
  };
}
