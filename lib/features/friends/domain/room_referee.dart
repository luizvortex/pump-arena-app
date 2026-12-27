import '../../duel/domain/duel.dart';
import '../../duel/domain/duel_gateway.dart';
import 'friend_gateway.dart';
import 'friends.dart';

/// Conta a partida marcada em [room].
class RoomReferee implements DuelReferee {
  RoomReferee(this._gateway, this.room, {this.now = DateTime.now});

  /// Entre uma pergunta e outra, à espera do resultado.
  static const poll = Duration(milliseconds: 1500);

  /// Quanto tempo seguido sem conexão até desistir.
  static const patience = Duration(seconds: 30);

  final FriendGateway _gateway;

  /// Como estava quando a partida começou: os lugares não mudam no meio.
  final Room room;
  final DateTime Function() now;

  @override
  Future<DuelScore> report(Duel duel, int reps) => _guard(
    () async => _score(await _gateway.report(room.id, room.round, reps)),
  );

  @override
  Future<DuelResult> finish(Duel duel, int reps) async {
    DateTime? failingSince;
    while (true) {
      try {
        final score = await _guard(
          () => _gateway.finish(room.id, room.round, reps),
        );
        if (score.settled) {
          return DuelResult(
            score: _score(score),
            outcome: switch (score.winner) {
              null => DuelOutcome.draw,
              final team when team == room.me.seat % 2 => DuelOutcome.win,
              _ => DuelOutcome.loss,
            },
          );
        }
        failingSince = null;
      } on DuelFailure catch (failure) {
        failingSince ??= now();
        if (failure.error != DuelError.offline ||
            now().difference(failingSince) >= patience) {
          rethrow;
        }
      }
      await Future<void>.delayed(poll);
    }
  }

  DuelScore _score(RoomScore score) {
    int reps(int seat) => score.reps[seat];
    bool left(int seat) => score.left.elementAtOrNull(seat) ?? false;
    final me = room.me.seat;
    final rivals = room.side(mine: false);
    final mate = room.side(mine: true).where((seat) => seat != me).firstOrNull;
    return DuelScore(
      mine: reps(me),
      rival: reps(rivals.first),
      rivalLeft: left(rivals.first),
      team: mate == null
          ? null
          : (
              mate: reps(mate),
              rivalMate: reps(rivals.last),
              mateLeft: left(mate),
              rivalMateLeft: left(rivals.last),
            ),
    );
  }

  static Future<T> _guard<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on FriendFailure catch (failure, stack) {
      Error.throwWithStackTrace(
        DuelFailure(switch (failure.error) {
          FriendError.offline => DuelError.offline,
          FriendError.signedOut => DuelError.signedOut,
          _ => DuelError.unknown,
        }),
        stack,
      );
    }
  }
}
