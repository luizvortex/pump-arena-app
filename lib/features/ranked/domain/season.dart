import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';

/// Um lugar na classificação.
class SeasonSpot {
  const SeasonSpot({
    required this.place,
    required this.card,
    required this.points,
    this.me = false,
  });

  factory SeasonSpot.fromJson(Map<String, Object?> json) => SeasonSpot(
    place: json['place'] as int,
    card: DuelCard.fromJson(json['card'] as Map<String, Object?>),
    points: json['points'] as int,
    me: json['me'] as bool,
  );

  final int place;
  final DuelCard card;
  final int points;
  final bool me;
}

/// Como terminou a temporada passada de quem joga.
class SeasonEnd {
  const SeasonEnd({
    required this.month,
    required this.place,
    required this.points,
    required this.gold,
  });

  factory SeasonEnd.fromJson(Map<String, Object?> json) => SeasonEnd(
    month: json['month'] as int,
    place: json['place'] as int,
    points: json['points'] as int,
    gold: json['gold'] as int,
  );

  final int month;
  final int place;
  final int points;
  final int gold;
}

/// A classificação do mês em um modo. As runas e os andares não voltam ao
/// começo. Quem calcula é o servidor (supabase/migrations, temporadas); os
/// valores daqui servem para mostrar e precisam ser os mesmos de lá.
class Season {
  const Season({
    required this.number,
    required this.month,
    required this.startsAt,
    required this.endsAt,
    this.players = 0,
    this.top = const [],
    this.place,
    this.points = 0,
    this.duels = 0,
    this.today = 0,
    this.out = false,
    this.last,
  });

  factory Season.fromJson(Map<String, Object?> json, DateTime now) => Season(
    number: json['number'] as int,
    month: json['month'] as int,
    startsAt: now.add(Duration(seconds: json['starts_in_s'] as int)),
    endsAt: now.add(Duration(seconds: json['ends_in_s'] as int)),
    players: json['players'] as int,
    top: [
      for (final spot in json['top'] as List<Object?>)
        SeasonSpot.fromJson(spot as Map<String, Object?>),
    ],
    place: json['place'] as int?,
    points: json['points'] as int,
    duels: json['duels'] as int,
    today: json['today'] as int,
    out: json['out'] as bool,
    last: switch (json['last']) {
      final Map<String, Object?> last => SeasonEnd.fromJson(last),
      _ => null,
    },
  );

  static const duelsPerDay = 5;
  static const duelsForPrize = 10;
  static const duelsPerRival = 3;

  /// Até que lugar, e quanto de ouro.
  static const prizes = [
    (last: 1, gold: 500),
    (last: 3, gold: 300),
    (last: 10, gold: 200),
    (last: 50, gold: 100),
  ];

  /// O de todos os outros.
  static const smallPrize = 50;

  static const _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  static String monthName(int month) => _months[month - 1];

  static int prizeOf(int place) =>
      prizes.where((prize) => place <= prize.last).firstOrNull?.gold ??
      smallPrize;

  final int number;
  final int month;

  /// No relógio deste aparelho.
  final DateTime startsAt;
  final DateTime endsAt;

  final int players;

  /// Os 50 primeiros.
  final List<SeasonSpot> top;

  /// O lugar de quem joga; nulo antes do primeiro duelo do mês.
  final int? place;
  final int points;

  /// Quantos já valeram, no mês e hoje.
  final int duels;
  final int today;

  /// Fora da classificação, por contagens impossíveis.
  final bool out;
  final SeasonEnd? last;
}

/// De onde vem a classificação. As falhas chegam como [DuelFailure].
abstract interface class SeasonGateway {
  Future<Season> season(Exercise mode);
}
