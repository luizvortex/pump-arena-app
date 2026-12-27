import 'dart:math';

import '../../duel/domain/duel.dart';
import 'crest.dart';

/// Do mais alto ao mais baixo. O servidor confere tudo de novo; o que está
/// aqui só decide quais botões aparecem.
enum ClanRole {
  leader('Mestre'),
  vice('Vice-Mestre'),
  captain('Capitão'),
  hunter('Caçador');

  const ClanRole(this.label);
  final String label;

  /// Um cargo que este app não conhece fica com o menor poder.
  static ClanRole read(Object? code) =>
      values.firstWhere((r) => r.name == code, orElse: () => hunter);

  bool get canEdit => index <= vice.index;
  bool get canAnswer => index <= captain.index;

  bool canKick(ClanRole other) => canAnswer && other.index > index;

  /// Sempre um degrau. Promover um Vice-Mestre passa a liderança.
  bool canPromote(ClanRole other) => switch (this) {
    leader => other != leader,
    vice => other == hunter,
    _ => false,
  };

  bool canDemote(ClanRole other) => switch (this) {
    leader => other == vice || other == captain,
    vice => other == captain,
    _ => false,
  };

  ClanRole get above => values[max(0, index - 1)];
  ClanRole get below => values[min(values.length - 1, index + 1)];
}

/// Como se entra em um clã.
enum ClanEntry {
  open('Aberto', 'Quem quiser entra na hora'),
  request('Por pedido', 'Mestre, Vice ou Capitão aceita'),
  closed('Fechado', 'Ninguém entra nem pede');

  const ClanEntry(this.label, this.detail);
  final String label;
  final String detail;

  static ClanEntry read(Object? code) =>
      values.firstWhere((e) => e.name == code, orElse: () => closed);
}

/// O que aparece de um clã nas listas.
class ClanBrief {
  const ClanBrief({
    required this.id,
    required this.tag,
    required this.name,
    this.crest = const Crest(),
    this.entry = ClanEntry.open,
    this.minRunes = 0,
    this.level = 1,
    this.count = 1,
    this.max = 30,
  });

  factory ClanBrief.fromJson(Map<String, Object?> json) {
    final tag = json['tag'] as String;
    return ClanBrief(
      id: json['id'] as String,
      tag: tag.startsWith('#') ? tag : '#$tag',
      name: json['name'] as String,
      crest: Crest.fromJson(json['crest']),
      entry: ClanEntry.read(json['entry']),
      minRunes: json['min_runes'] as int,
      level: json['level'] as int,
      count: json['count'] as int,
      max: json['max'] as int? ?? 30,
    );
  }

  static const maxLevel = 10;

  final String id;

  /// Única, com o # na frente.
  final String tag;
  final String name;
  final Crest crest;
  final ClanEntry entry;

  /// Vale a melhor torre da pessoa.
  final int minRunes;
  final int level;
  final int count;
  final int max;

  bool get full => count >= max;
}

/// Um clã visto por quem está de fora.
class ClanPreview {
  const ClanPreview({
    required this.brief,
    this.description = '',
    this.members = const [],
  });

  factory ClanPreview.fromJson(Map<String, Object?> json) => ClanPreview(
    brief: ClanBrief.fromJson(json),
    description: json['description'] as String? ?? '',
    members: _list(json['members'], ClanMember.fromJson),
  );

  final ClanBrief brief;
  final String description;

  /// Por cargo e runas.
  final List<ClanMember> members;
}

class ClanMember {
  const ClanMember({
    required this.id,
    required this.card,
    this.role = ClanRole.hunter,
    this.runes = 0,
    this.blows = 0,
  });

  factory ClanMember.fromJson(Map<String, Object?> json) => ClanMember(
    id: json['member'] as String,
    card: _card(json['card']),
    role: ClanRole.read(json['role']),
    runes: json['runes'] as int,
    blows: json['blows'] as int? ?? 0,
  );

  final String id;
  final DuelCard card;
  final ClanRole role;

  /// A melhor torre de agora.
  final int runes;

  /// Golpes na Fenda desta semana.
  final int blows;
}

/// Alguém que quer entrar.
class ClanRequest {
  const ClanRequest({required this.id, required this.card, this.runes = 0});

  factory ClanRequest.fromJson(Map<String, Object?> json) => ClanRequest(
    id: json['request'] as String,
    card: _card(json['card']),
    runes: json['runes'] as int,
  );

  final String id;
  final DuelCard card;
  final int runes;
}

/// A Fenda da Semana. Os valores precisam ser os mesmos do servidor.
class ClanRift {
  const ClanRift({
    required this.endsAt,
    this.boss = 0,
    this.hp = 0,
    this.damage = 0,
    this.goals = const [40, 70, 100],
    this.reached = 0,
    this.blows = 0,
    this.today = 0,
    this.days = 0,
    this.enough = false,
  });

  factory ClanRift.fromJson(Map<String, Object?> json, DateTime now) {
    final mine = json['mine'] as Map<String, Object?>;
    return ClanRift(
      endsAt: now.add(Duration(seconds: json['ends_in_s'] as int)),
      boss: json['boss'] as int,
      hp: json['hp'] as int,
      damage: json['damage'] as int,
      goals: [...(json['goals'] as List<Object?>).cast<int>()],
      reached: json['reached'] as int,
      blows: mine['blows'] as int,
      today: mine['today'] as int,
      days: mine['days'] as int,
      enough: mine['enough'] as bool,
    );
  }

  static const dailyBlows = 120;
  static const bestDays = 4;

  /// Golpes na semana para receber os marcos.
  static const enoughBlows = 60;

  /// Ouro de cada marco, na ordem de [goals].
  static const gold = [50, 75, 125];

  /// Quem veio nesta semana, em um rodízio que o servidor escolhe.
  final int boss;
  final int hp;
  final int damage;

  /// Marcos, em porcentagem da vida.
  final List<int> goals;

  /// Quantos marcos já foram alcançados.
  final int reached;

  /// No relógio deste aparelho.
  final DateTime endsAt;

  /// A parte de quem está jogando.
  final int blows;
  final int today;
  final int days;
  final bool enough;

  int get left => max(0, hp - damage);

  /// Vida que resta, de 0 a 1.
  double get life => hp == 0 ? 1 : left / hp;
  bool get defeated => hp > 0 && damage >= hp;
}

/// Um acontecimento do mural.
enum ClanEvent {
  joined,
  left,
  kicked,
  promoted,
  demoted,
  leader,
  goal,
  gift,
  phrase,
  founded,
  war,
  warWon,
  warLost,
  warDraw,
}

class ClanLine {
  const ClanLine({
    required this.id,
    required this.event,
    required this.ago,
    this.who,
    this.member,
    this.value,
  });

  /// Nula se este app ainda não conhece o acontecimento.
  static ClanLine? read(Map<String, Object?> json, DateTime serverNow) {
    final event = ClanEvent.values
        .where((e) => e.name == json['kind'])
        .firstOrNull;
    if (event == null) return null;
    return ClanLine(
      id: '${json['id']}',
      event: event,
      ago: serverNow.difference(DateTime.parse(json['at'] as String)),
      who: json['who'] as String?,
      member: json['member'] as String?,
      value: json['value'] as int?,
    );
  }

  final String id;
  final ClanEvent event;

  /// Há quanto tempo, no momento da resposta.
  final Duration ago;
  final String? who;

  /// Quem fez, se ainda está no clã.
  final String? member;

  /// O código da frase, a porcentagem do marco ou o cargo novo (1 é
  /// Capitão, 2 é Vice-Mestre).
  final int? value;
}

/// Um pedido de fôlego aberto.
class ClanAsk {
  const ClanAsk({
    required this.id,
    required this.card,
    required this.endsAt,
    this.mine = false,
    this.got = 0,
    this.want = most,
    this.given = false,
  });

  factory ClanAsk.fromJson(Map<String, Object?> json, DateTime now) => ClanAsk(
    id: json['ask'] as String,
    card: _card(json['card']),
    endsAt: now.add(Duration(seconds: json['ends_in_s'] as int)),
    mine: json['mine'] as bool,
    got: json['got'] as int,
    want: json['want'] as int? ?? most,
    given: json['given'] as bool,
  );

  /// Fôlego por pedido.
  static const most = 2;
  static const every = Duration(hours: 8);
  static const giftsPerDay = 3;
  static const giftGold = 10;

  final String id;
  final DuelCard card;
  final DateTime endsAt;
  final bool mine;
  final int got;
  final int want;

  /// Já doei neste pedido.
  final bool given;
}

/// O meu clã por dentro.
class Clan {
  const Clan({
    required this.brief,
    required this.rift,
    this.description = '',
    this.xp = 0,
    this.members = const [],
    this.requests = const [],
    this.wall = const [],
    this.asks = const [],
  });

  factory Clan.fromJson(
    Map<String, Object?> json, {
    required DateTime serverNow,
    required DateTime now,
  }) => Clan(
    brief: ClanBrief.fromJson(json),
    description: json['description'] as String? ?? '',
    xp: json['xp'] as int,
    members: _list(json['members'], ClanMember.fromJson),
    requests: _list(json['requests'], ClanRequest.fromJson),
    rift: ClanRift.fromJson(json['rift'] as Map<String, Object?>, now),
    wall: [
      ..._list(json['wall'], (line) => ClanLine.read(line, serverNow)).nonNulls,
    ],
    asks: _list(json['asks'], (ask) => ClanAsk.fromJson(ask, now)),
  );

  final ClanBrief brief;
  final String description;

  /// Toda a experiência que o clã já ganhou.
  final int xp;
  final List<ClanMember> members;

  /// Vazia para quem não pode responder.
  final List<ClanRequest> requests;
  final ClanRift rift;

  /// Do mais novo ao mais antigo.
  final List<ClanLine> wall;
  final List<ClanAsk> asks;

  /// Quem ajudou na Fenda, do maior ao menor. Quem ainda não ajudou não
  /// aparece em lugar nenhum: a ausência não se cobra.
  List<ClanMember> get helpers => [
    for (final m in members)
      if (m.blows > 0) m,
  ]..sort((a, b) => b.blows.compareTo(a.blows));

  /// Experiência dentro do nível e quanto ele pede; nula no nível máximo.
  ({int now, int needed})? get toNext {
    final level = brief.level;
    if (level >= ClanBrief.maxLevel) return null;
    // Do nível n ao seguinte são 6n; até o nível n já foram 3n(n - 1).
    final needed = 6 * level;
    return (
      now: (xp - 3 * level * (level - 1)).clamp(0, needed),
      needed: needed,
    );
  }
}

/// Quem está jogando, dentro do clã.
class ClanMe {
  const ClanMe({
    required this.member,
    required this.role,
    this.askAt,
    this.giftsLeft = ClanAsk.giftsPerDay,
  });

  factory ClanMe.fromJson(Map<String, Object?> json, DateTime now) => ClanMe(
    member: json['member'] as String,
    role: ClanRole.read(json['role']),
    askAt: _after(json['ask_wait_s'], now),
    giftsLeft: json['gifts_left'] as int,
  );

  final String member;
  final ClanRole role;

  /// Quando dá para pedir fôlego de novo; nulo se já dá.
  final DateTime? askAt;

  /// Doações que restam hoje.
  final int giftsLeft;
}

/// Tudo o que o servidor conta ao abrir a aba.
class ClanHome {
  const ClanHome({
    this.gold = 0,
    this.waitUntil,
    this.clan,
    this.me,
    this.sent = const {},
  });

  factory ClanHome.fromJson(Map<String, Object?> json, DateTime now) {
    final serverNow = DateTime.parse(json['now'] as String);
    return ClanHome(
      gold: json['gold'] as int,
      waitUntil: _after(json['wait_s'], now),
      clan: switch (json['clan']) {
        final Map<String, Object?> clan => Clan.fromJson(
          clan,
          serverNow: serverNow,
          now: now,
        ),
        _ => null,
      },
      me: switch (json['me']) {
        final Map<String, Object?> me => ClanMe.fromJson(me, now),
        _ => null,
      },
      sent: {...?(json['requests_sent'] as List<Object?>?)?.cast<String>()},
    );
  }

  /// Quanto quem sai de um clã espera para entrar em outro.
  static const wait = Duration(hours: 1);

  /// Todo o ouro que os clãs já deram.
  final int gold;

  /// Quando dá para entrar em um clã; nulo se já dá.
  final DateTime? waitUntil;
  final Clan? clan;
  final ClanMe? me;

  /// Clãs em que há um pedido de entrada aberto.
  final Set<String> sent;
}

/// O que se escolhe ao fundar ou editar.
class ClanDraft {
  const ClanDraft({
    required this.name,
    required this.crest,
    this.description = '',
    this.entry = ClanEntry.open,
    this.minRunes = 0,
  });

  static const nameMin = 3;
  static const nameMax = 16;
  static const descriptionMax = 120;
  static const runesMax = 2000;
  static const runesStep = 100;

  /// As mesmas letras que o servidor aceita, em `clan_name`.
  static final _allowed = RegExp(r'^[A-Za-z0-9À-ÖØ-öø-ÿ -]+$');
  static final _onlySigns = RegExp(r'^[ -]*$');

  final String name;
  final String description;
  final Crest crest;
  final ClanEntry entry;
  final int minRunes;

  /// Sem espaços sobrando, como o servidor guarda.
  static String tidy(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// O que falta no nome; nulo se está bom.
  static String? problemWith(String name) {
    final tidied = tidy(name);
    if (tidied.length < nameMin || _onlySigns.hasMatch(tidied)) {
      return 'Use pelo menos $nameMin letras';
    }
    if (tidied.length > nameMax) return 'Use até $nameMax letras';
    if (!_allowed.hasMatch(tidied)) return 'Só letras, números, espaço e hífen';
    return null;
  }

  Map<String, Object?> toJson() => {
    'name': tidy(name),
    'description': description.trim(),
    'crest': crest.toJson(),
    'entry': entry.name,
    'min_runes': minRunes,
  };
}

DuelCard _card(Object? json) => DuelCard.fromJson(json as Map<String, Object?>);

DateTime? _after(Object? seconds, DateTime now) => switch (seconds) {
  final int s when s > 0 => now.add(Duration(seconds: s)),
  _ => null,
};

List<T> _list<T>(Object? json, T Function(Map<String, Object?>) read) => [
  for (final item in json as List<Object?>? ?? const [])
    read(item as Map<String, Object?>),
];
