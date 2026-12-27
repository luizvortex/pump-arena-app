import 'dart:async';

import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan_war.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';

/// Servidor de clãs de mentira: anota o que recebeu e responde [state].
class FakeClans implements ClanGateway {
  FakeClans([this.state = const ClanHome()]);

  ClanHome state;

  /// Nula: nenhuma guerra, com o ouro de [state].
  ClanWarRoom? warRoom;

  /// Falha em toda chamada enquanto não for nulo.
  ClanError? error;

  /// Falha só nestas, pelo nome.
  final errors = <String, ClanError>{};

  /// Se houver, as respostas esperam por ele.
  Completer<void>? gate;
  List<ClanBrief> found = const [];
  final calls = <String>[];

  /// O que cada ação faz com [state].
  final effects = <String, ClanHome Function()>{};
  Map<Exercise, int>? struck;
  ClanDraft? draft;

  Future<ClanHome> _do(String name, [Object? detail]) async {
    calls.add(detail == null ? name : '$name $detail');
    await gate?.future;
    if (error ?? errors[name] case final error?) throw ClanFailure(error);
    return state = effects[name]?.call() ?? state;
  }

  int count(String name) =>
      calls.where((c) => c == name || c.startsWith('$name ')).length;

  @override
  Future<ClanHome> home() => _do('home');

  @override
  Future<List<ClanBrief>> search(String query, {bool openOnly = false}) async {
    await _do('search', '"$query"${openOnly ? ' livres' : ''}');
    return [
      for (final clan in found)
        if ((clan.name.toLowerCase().contains(query.toLowerCase()) ||
                clan.tag == query) &&
            (!openOnly || clan.entry == ClanEntry.open))
          clan,
    ];
  }

  @override
  Future<ClanPreview> view(String clan) async {
    await _do('view', clan);
    return ClanPreview(
      brief: found.firstWhere((c) => c.id == clan),
      description: 'Treino leve, riso solto e a Fenda fechada no domingo.',
      members: [
        for (final m in people.take(4))
          ClanMember(id: m.id, card: m.card, role: m.role, runes: m.runes),
      ],
    );
  }

  @override
  Future<ClanHome> create(ClanDraft draft, DuelCard card) {
    this.draft = draft;
    return _do('create', card.name);
  }

  @override
  Future<ClanHome> edit(ClanDraft draft) {
    this.draft = draft;
    return _do('edit');
  }

  @override
  Future<ClanHome> join(String clan, DuelCard card) => _do('join', clan);
  @override
  Future<ClanHome> cancel(String clan) => _do('cancel', clan);
  @override
  Future<ClanHome> answer(String request, {required bool accept}) =>
      _do('answer', '$request $accept');
  @override
  Future<ClanHome> leave() => _do('leave');
  @override
  Future<ClanHome> kick(String member) => _do('kick', member);
  @override
  Future<ClanHome> changeRole(String member, {required bool up}) =>
      _do('role', '$member $up');
  @override
  Future<ClanHome> disband() => _do('disband');
  @override
  Future<ClanHome> say(int phrase) => _do('say', phrase);
  @override
  Future<ClanHome> ask(int amount) => _do('ask', amount);
  @override
  Future<ClanHome> give(String ask) => _do('give', ask);
  @override
  Future<ClanHome> strike(Map<Exercise, int> reps) {
    struck = reps;
    return _do('strike');
  }

  /// O que cada ação faz com [warRoom].
  final warEffects = <String, ClanWarRoom>{};

  Future<ClanWarRoom> _war(String name) async {
    await _do(name);
    return (warRoom = warEffects[name] ?? warRoom) ??
        ClanWarRoom(gold: state.gold);
  }

  @override
  Future<ClanWarRoom> war() => _war('war');
  @override
  Future<ClanWarRoom> findWar() => _war('findWar');
  @override
  Future<ClanWarRoom> cancelWar() => _war('cancelWar');

  @override
  Future<ClanHome> updateCard(DuelCard card) => _do('card', card.name);
  @override
  Future<void> report(
    ClanReport reason, {
    required String clan,
    String? member,
  }) => _do('report', '${reason.name} $clan $member');
}

DuelCard _card(
  String name,
  HunterClass hunterClass,
  HairStyle hair, {
  BodyType body = BodyType.male,
  Outfit outfit = Outfit.hoodie,
  Beard beard = Beard.none,
  int color = 0,
  int skin = 1,
}) => DuelCard(
  name: name,
  hunterClass: hunterClass,
  avatar: Avatar(
    body: body,
    hair: hair,
    outfit: outfit,
    beard: beard,
    hairColor: color,
    skin: skin,
  ),
);

/// Um de cada cargo, e alguém que ainda não golpeou nesta semana.
final people = [
  ClanMember(
    id: 'dandara',
    card: _card(
      'Dandara',
      HunterClass.barbarian,
      HairStyle.afro,
      body: BodyType.female,
      outfit: Outfit.armor,
      skin: 5,
    ),
    role: ClanRole.leader,
    runes: 1240,
    blows: 348,
  ),
  ClanMember(
    id: 'icaro',
    card: _card(
      'Ícaro',
      HunterClass.monk,
      HairStyle.swept,
      outfit: Outfit.cloak,
      beard: Beard.stubble,
      color: 3,
    ),
    role: ClanRole.vice,
    runes: 980,
    blows: 412,
  ),
  ClanMember(
    id: 'yara',
    card: _card(
      'Yara',
      HunterClass.warrior,
      HairStyle.braid,
      body: BodyType.female,
      outfit: Outfit.jacket,
      skin: 3,
    ),
    role: ClanRole.captain,
    runes: 720,
    blows: 190,
  ),
  ClanMember(
    id: 'luiz',
    card: _card(
      'Luiz',
      HunterClass.warrior,
      HairStyle.undercut,
      beard: Beard.goatee,
      outfit: Outfit.jacket,
    ),
    runes: 655,
    blows: 156,
  ),
  ClanMember(
    id: 'tome',
    card: _card(
      'Tomé',
      HunterClass.barbarian,
      HairStyle.buzz,
      beard: Beard.full,
      outfit: Outfit.tank,
      skin: 4,
    ),
    runes: 410,
    blows: 64,
  ),
  ClanMember(
    id: 'bento',
    card: _card('Bento', HunterClass.monk, HairStyle.curly, skin: 2, color: 2),
    runes: 90,
  ),
];

const wolves = Crest(
  shape: CrestShape.kite,
  field: CrestField.rays,
  symbol: CrestSymbol.wolf,
  frame: CrestFrame.ice,
  colorA: CrestColor.navy,
  colorB: CrestColor.blue,
);

const recommended = [
  ClanBrief(
    id: 'corvos',
    tag: '#K7RW2P',
    name: 'Corvos do Sul',
    crest: Crest(
      shape: CrestShape.hexagon,
      field: CrestField.chevron,
      symbol: CrestSymbol.raven,
      colorA: CrestColor.violet,
      colorB: CrestColor.navy,
    ),
    level: 4,
    count: 22,
  ),
  ClanBrief(
    id: 'coroa',
    tag: '#C3RT9X',
    name: 'Coroa de Ferro',
    crest: Crest(
      shape: CrestShape.iberian,
      field: CrestField.quarterly,
      symbol: CrestSymbol.crown,
      frame: CrestFrame.gold,
      colorA: CrestColor.crimson,
      colorB: CrestColor.coal,
      colorC: CrestColor.gold,
    ),
    entry: ClanEntry.request,
    minRunes: 400,
    level: 7,
    count: 27,
  ),
  ClanBrief(
    id: 'raiz',
    tag: '#R4XZ8M',
    name: 'Raiz Antiga',
    crest: Crest(
      shape: CrestShape.scalloped,
      field: CrestField.bend,
      symbol: CrestSymbol.tree,
      frame: CrestFrame.thorns,
      colorA: CrestColor.forest,
      colorB: CrestColor.coal,
      colorC: CrestColor.jade,
    ),
    level: 2,
    count: 9,
  ),
];

final asks = [
  ClanAsk(
    id: 'a1',
    card: people[2].card,
    endsAt: DateTime.now().add(const Duration(hours: 5)),
    got: 1,
  ),
  ClanAsk(
    id: 'a2',
    card: people[4].card,
    endsAt: DateTime.now().add(const Duration(hours: 2)),
    given: true,
    got: 1,
  ),
];

ClanLine _line(ClanEvent event, Duration ago, {ClanMember? by, int? value}) =>
    ClanLine(
      id: '${ago.inMinutes}',
      event: event,
      ago: ago,
      who: by?.card.name,
      member: by?.id,
      value: value,
    );

final wall = [
  _line(ClanEvent.phrase, const Duration(minutes: 4), by: people[1], value: 7),
  _line(ClanEvent.goal, const Duration(minutes: 9), value: 70),
  _line(ClanEvent.phrase, const Duration(minutes: 40), by: people[3], value: 4),
  _line(ClanEvent.gift, const Duration(minutes: 44), by: people[0], value: 1),
  _line(ClanEvent.phrase, const Duration(hours: 3), by: people[0], value: 11),
  _line(ClanEvent.joined, const Duration(minutes: 181), by: people[5]),
  _line(ClanEvent.promoted, const Duration(days: 1), by: people[2], value: 1),
  _line(ClanEvent.founded, const Duration(days: 12), by: people[0]),
];

/// Um clã em andamento, visto por [me].
ClanHome inClan({
  String me = 'luiz',
  int boss = 0,
  int damage = 1170,
  int reached = 2,
  int blows = 156,
  int today = 84,
  int days = 2,
  bool enough = true,
  int giftsLeft = 2,
  Duration? askWait,
  List<ClanMember>? members,
  List<ClanAsk>? open,
  List<ClanLine>? lines,
}) {
  final shown = members ?? people;
  final role = shown.firstWhere((m) => m.id == me).role;
  return ClanHome(
    gold: 125,
    me: ClanMe(
      member: me,
      role: role,
      giftsLeft: giftsLeft,
      askAt: askWait == null ? null : DateTime.now().add(askWait),
    ),
    clan: Clan(
      brief: ClanBrief(
        id: 'lobos',
        tag: '#LB7QX4',
        name: 'Lobos da Noite',
        crest: wolves,
        level: 3,
        count: shown.length,
      ),
      description: 'Ninguém caça sozinho.',
      xp: 25,
      members: shown,
      requests: [
        if (role.canAnswer)
          ClanRequest(
            id: 'r1',
            card: _card(
              'Aisha',
              HunterClass.monk,
              HairStyle.bun,
              body: BodyType.female,
              outfit: Outfit.cloak,
              skin: 4,
            ),
            runes: 530,
          ),
      ],
      rift: ClanRift(
        boss: boss,
        hp: damage == 0 ? 0 : 1440,
        damage: damage,
        reached: reached,
        endsAt: DateTime.now().add(const Duration(days: 2, hours: 14)),
        blows: blows,
        today: today,
        days: days,
        enough: enough,
      ),
      wall: lines ?? wall,
      asks: open ?? asks,
    ),
  );
}

/// Uma guerra pela metade, ou acabada com [result].
ClanWarRoom warring({
  WarResult? result,
  bool taking = true,
  int blows = 156,
  bool quiet = false,
}) => ClanWarRoom(
  gold: 325,
  war: ClanWar(
    size: 5,
    endsAt: DateTime.now().add(const Duration(days: 1, hours: 7, minutes: 5)),
    result: result,
    taking: taking,
    blows: taking ? blows : 0,
    mine: WarSide(
      name: 'Lobos do Norte',
      crest: wolves,
      points: quiet ? 0 : 812,
      people: [
        if (!quiet)
          for (final (i, n) in const [208, 192, 164, 156, 92, 24].indexed)
            WarFighter(
              card: people[i].card,
              blows: n,
              me: people[i].id == 'dandara',
            ),
      ],
    ),
    rival: WarSide(
      name: recommended.first.name,
      crest: recommended.first.crest,
      points: quiet ? 0 : 764,
      people: [
        if (!quiet)
          for (final (i, n) in const [240, 180, 164, 120, 60].indexed)
            WarFighter(card: people[people.length - 1 - i].card, blows: n),
      ],
    ),
  ),
);
