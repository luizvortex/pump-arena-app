import '../../duel/domain/duel.dart';
import 'crest.dart';

/// Quem já deu golpe na guerra.
class WarFighter {
  const WarFighter({required this.card, required this.blows, this.me = false});

  factory WarFighter.fromJson(Map<String, Object?> json) => WarFighter(
    card: DuelCard.fromJson(json['card'] as Map<String, Object?>),
    blows: json['blows'] as int,
    me: json['me'] as bool,
  );

  final DuelCard card;
  final int blows;
  final bool me;
}

/// Um dos dois clãs.
class WarSide {
  const WarSide({
    required this.name,
    required this.points,
    this.crest = const Crest(),
    this.people = const [],
  });

  factory WarSide.fromJson(Map<String, Object?> json) => WarSide(
    name: json['name'] as String,
    crest: Crest.fromJson(json['crest']),
    points: json['points'] as int,
    people: [
      for (final p in json['people'] as List<Object?>)
        WarFighter.fromJson(p as Map<String, Object?>),
    ],
  );

  final String name;
  final Crest crest;
  final int points;

  /// Do maior ao menor. Quem ainda não ajudou não aparece.
  final List<WarFighter> people;
}

/// A ordem é a do servidor: -1, 0 e 1.
enum WarResult {
  lost(30),
  draw(60),
  won(100);

  const WarResult(this.gold);

  /// Ouro para quem deu [ClanWar.enoughBlows].
  final int gold;
}

/// Dois clãs somando golpes. Os valores precisam ser os mesmos do servidor.
class ClanWar {
  const ClanWar({
    required this.mine,
    required this.rival,
    required this.size,
    required this.endsAt,
    this.result,
    this.taking = true,
    this.blows = 0,
  });

  factory ClanWar.fromJson(Map<String, Object?> json, DateTime now) => ClanWar(
    mine: WarSide.fromJson(json['mine'] as Map<String, Object?>),
    rival: WarSide.fromJson(json['rival'] as Map<String, Object?>),
    size: json['size'] as int,
    endsAt: now.add(Duration(seconds: json['ends_in_s'] as int)),
    result: switch (json['result']) {
      final int n => WarResult.values[n + 1],
      _ => null,
    },
    taking: json['in'] as bool,
    blows: json['blows'] as int,
  );

  static const days = 3;
  static const bestDays = 2;
  static const leastMembers = 3;
  static const enoughBlows = 60;

  final WarSide mine;
  final WarSide rival;

  /// Quantos de cada clã contam: o tamanho do menor.
  final int size;

  /// No relógio deste aparelho.
  final DateTime endsAt;

  /// Nulo enquanto a guerra corre.
  final WarResult? result;

  /// Quem joga já estava no clã quando ela começou.
  final bool taking;

  /// Os golpes de quem joga que valem nela.
  final int blows;

  bool get enough => blows >= enoughBlows;
}

/// O que o servidor conta sobre as guerras do clã.
class ClanWarRoom {
  const ClanWarRoom({this.gold = 0, this.searching = false, this.war});

  factory ClanWarRoom.fromJson(Map<String, Object?> json, DateTime now) =>
      ClanWarRoom(
        gold: json['gold'] as int,
        searching: json['searching'] as bool,
        war: switch (json['war']) {
          final Map<String, Object?> war => ClanWar.fromJson(war, now),
          _ => null,
        },
      );

  /// Todo o ouro que os clãs já deram, com o prêmio que esta chamada pagou.
  final int gold;
  final bool searching;
  final ClanWar? war;

  /// Dá para procurar outra.
  bool get free => !searching && (war == null || war!.result != null);
}
