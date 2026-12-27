import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';

/// Amizade ou pedido; [id] é o número dela, e não o da pessoa.
class Friend {
  const Friend({
    required this.id,
    required this.card,
    this.online = false,
    this.playing = false,
  });

  factory Friend.fromJson(Map<String, Object?> json) => Friend(
    id: json['id']! as String,
    card: DuelCard.fromJson(json['card']! as Map<String, Object?>),
    online: json['online'] == true,
    playing: json['playing'] == true,
  );

  final String id;
  final DuelCard card;
  final bool online;
  final bool playing;
}

/// Tudo o que a tela de amigos mostra.
class Friends {
  const Friends({
    required this.code,
    this.friends = const [],
    this.received = const [],
    this.sent = const [],
  });

  factory Friends.fromJson(Map<String, Object?> json) {
    List<Friend> list(String key) => [
      for (final friend in json[key]! as List<Object?>)
        Friend.fromJson(friend! as Map<String, Object?>),
    ];
    return Friends(
      code: json['code']! as String,
      friends: list('friends'),
      received: list('received'),
      sent: list('sent'),
    );
  }

  /// O próprio, sem o "#".
  final String code;
  final List<Friend> friends;

  /// Pedidos à espera da resposta desta pessoa, e os que ela fez.
  final List<Friend> received;
  final List<Friend> sent;
}

class RoomInvite {
  const RoomInvite({
    required this.room,
    required this.size,
    required this.exercise,
    required this.from,
  });

  factory RoomInvite.fromJson(Map<String, Object?> json) => RoomInvite(
    room: json['room']! as String,
    size: json['size']! as int,
    exercise: Exercise.values.byName(json['exercise']! as String),
    from: DuelCard.fromJson(json['from']! as Map<String, Object?>),
  );

  final String room;
  final int size;
  final Exercise exercise;
  final DuelCard from;
}

/// O que chega em qualquer tela.
class FriendPulse {
  const FriendPulse({
    this.requests = 0,
    this.online = 0,
    this.invites = const [],
  });

  factory FriendPulse.fromJson(Map<String, Object?> json) => FriendPulse(
    requests: json['requests']! as int,
    online: json['online']! as int,
    invites: [
      for (final invite in json['invites']! as List<Object?>)
        RoomInvite.fromJson(invite! as Map<String, Object?>),
    ],
  );

  final int requests;
  final int online;
  final List<RoomInvite> invites;
}

class RoomSeat {
  const RoomSeat({
    required this.seat,
    required this.card,
    this.me = false,
    this.host = false,
    this.ready = false,
    this.away = false,
  });

  factory RoomSeat.fromJson(Map<String, Object?> json) => RoomSeat(
    seat: json['seat']! as int,
    card: DuelCard.fromJson(json['card']! as Map<String, Object?>),
    me: json['me'] == true,
    host: json['host'] == true,
    ready: json['ready'] == true,
    away: json['away'] == true,
  );

  /// Par joga em um time, ímpar no outro.
  final int seat;
  final DuelCard card;
  final bool me;
  final bool host;
  final bool ready;

  /// Saiu do app ou perdeu a conexão.
  final bool away;
}

/// Uma sala de 1x1 ou 2x2. Continua aberta depois de cada partida.
class Room {
  const Room({
    required this.id,
    required this.code,
    required this.size,
    required this.exercise,
    required this.seats,
    this.round = 0,
    this.startsAt,
    this.seeking = false,
    this.invited = const {},
  });

  /// [local] traz a hora do servidor para o relógio deste aparelho.
  factory Room.fromJson(
    Map<String, Object?> json,
    DateTime Function(DateTime server) local,
  ) => Room(
    id: json['id']! as String,
    code: json['code']! as String,
    size: json['size']! as int,
    exercise: Exercise.values.byName(json['exercise']! as String),
    round: json['round']! as int,
    startsAt: switch (json['starts_at']) {
      final String at => local(DateTime.parse(at)),
      _ => null,
    },
    seeking: json['seeking'] == true,
    seats: [
      for (final seat in json['seats']! as List<Object?>)
        RoomSeat.fromJson(seat! as Map<String, Object?>),
    ],
    invited: {
      for (final id in json['invited']! as List<Object?>) id! as String,
    },
  );

  final String id;

  /// Sem o "#".
  final String code;

  /// 2 ou 4 lugares.
  final int size;
  final Exercise exercise;

  /// Quantas partidas já foram marcadas.
  final int round;

  /// Nulo enquanto espera.
  final DateTime? startsAt;

  /// O servidor está completando os lugares com desconhecidos.
  final bool seeking;
  final List<RoomSeat> seats;

  /// Amizades já chamadas.
  final Set<String> invited;

  String get title => size == 2 ? '1 x 1' : '2 x 2';
  RoomSeat get me => seats.firstWhere((seat) => seat.me);
  int get free => size - seats.length;
  RoomSeat? at(int seat) => seats.where((s) => s.seat == seat).firstOrNull;

  /// Os lugares do time desta pessoa ou os do outro.
  List<int> side({required bool mine}) => [
    for (var i = 0; i < size; i++)
      if ((i % 2 == me.seat % 2) == mine) i,
  ];

  /// A partida marcada; nula sem hora ou se falta alguém.
  Duel? get duel {
    final startsAt = this.startsAt;
    if (startsAt == null || seats.length < size) return null;
    DuelPlayer player(int seat) => DuelPlayer(at(seat)!.card);
    final rivals = side(mine: false);
    final mates = side(mine: true)..remove(me.seat);
    return Duel(
      id: '$id/$round',
      exercise: exercise,
      me: DuelPlayer(me.card),
      rival: player(rivals.first),
      mate: mates.isEmpty ? null : player(mates.single),
      rivalMate: rivals.length < 2 ? null : player(rivals.last),
      startsAt: startsAt,
      friendly: true,
    );
  }
}

/// O placar de uma partida, por lugar.
class RoomScore {
  const RoomScore({
    required this.reps,
    this.left = const [],
    this.settled = false,
    this.winner,
  });

  factory RoomScore.fromJson(Map<String, Object?> json) => RoomScore(
    reps: [for (final reps in json['reps']! as List<Object?>) reps! as int],
    left: [
      for (final left in json['left'] as List<Object?>? ?? const [])
        left == true,
    ],
    settled: json['settled'] == true,
    winner: json['winner'] as int?,
  );

  final List<int> reps;
  final List<bool> left;

  /// Todos terminaram ou o prazo acabou.
  final bool settled;

  /// Time que venceu, 0 ou 1; nulo no empate.
  final int? winner;
}
