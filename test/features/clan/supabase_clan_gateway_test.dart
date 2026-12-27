import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/clan/data/supabase_clan_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../fake_clans.dart';

void main() {
  late List<(String, Map<String, Object?>)> calls;
  late Object? Function() reply;
  late SupabaseClanGateway gateway;
  final sample =
      jsonDecode(File('test/fixtures/clan_home.json').readAsStringSync())
          as Map<String, Object?>;
  final card = people.first.card;

  setUp(() {
    calls = [];
    reply = () => sample;
    gateway = SupabaseClanGateway(
      rpc: (function, params) async {
        calls.add((function, params));
        return reply();
      },
    );
  });

  test('cada ação chama a função certa, com o que ela espera', () async {
    const draft = ClanDraft(
      name: ' Lobos  da Noite',
      crest: Crest(),
      minRunes: 300,
    );
    final rules = {
      'name': 'Lobos da Noite',
      'description': '',
      'crest': const Crest().toJson(),
      'entry': 'open',
      'min_runes': 300,
    };
    await gateway.home();
    await gateway.create(draft, card);
    await gateway.edit(draft);
    await gateway.join('c', card);
    await gateway.cancel('c');
    await gateway.answer('r', accept: true);
    await gateway.leave();
    await gateway.kick('m');
    await gateway.changeRole('m', up: false);
    await gateway.disband();
    await gateway.say(3);
    await gateway.ask(2);
    await gateway.give('a');
    await gateway.strike(const {Exercise.squat: 10, Exercise.pushUp: 9999});
    await gateway.updateCard(card);
    reply = () => null;
    await gateway.report(ClanReport.behavior, clan: 'c', member: 'm');
    expect(
      calls,
      [
        ('clan_home', <String, Object?>{}),
        ('clan_create', {...rules, 'card': card.toJson()}),
        ('clan_edit', rules),
        ('clan_join', {'id': 'c', 'card': card.toJson()}),
        ('clan_cancel', {'id': 'c'}),
        ('clan_answer', {'request': 'r', 'accept': true}),
        ('clan_leave', <String, Object?>{}),
        ('clan_kick', {'member': 'm'}),
        ('clan_role', {'member': 'm', 'up': false}),
        ('clan_disband', <String, Object?>{}),
        ('clan_say', {'phrase': 3}),
        ('clan_ask', {'amount': 2}),
        ('clan_give', {'ask': 'a'}),
        // Sempre os três, e nunca acima do que o servidor aceita.
        (
          'clan_strike',
          {
            'reps': {'pushUp': 2000, 'sitUp': 0, 'squat': 10},
          },
        ),
        ('clan_card', {'card': card.toJson()}),
        ('clan_report', {'clan': 'c', 'member': 'm', 'reason': 'behavior'}),
      ].map(
        (call) => predicate<(String, Map<String, Object?>)>(
          (made) =>
              made.$1 == call.$1 && jsonEncode(made.$2) == jsonEncode(call.$2),
          '$call',
        ),
      ),
    );
  });

  test('lê a busca e o clã de fora', () async {
    final brief = {
      for (final key in [
        'id', 'tag', 'name', 'crest', 'entry', 'min_runes', 'level', 'count', //
      ])
        key: (sample['clan']! as Map)[key],
    };
    reply = () => [brief];
    final found = await gateway.search(' lobos ', openOnly: true);
    expect(calls.single.$2, {'query': 'lobos', 'open_only': true});
    expect(found.single.name, 'Lobos do Norte');
    expect(found.single.crest.symbol, CrestSymbol.values[3]);
    // Moldura que este app ainda não tem: usa a comum.
    expect(found.single.crest.frame, const Crest().frame);
    reply = () => {
      ...brief,
      'description': 'Oi',
      'members': [
        {'member': 'm', 'card': card.toJson(), 'role': 'vice', 'runes': 10},
      ],
    };
    final clan = await gateway.view('c');
    expect(clan.description, 'Oi');
    expect(clan.members.single.role, ClanRole.vice);
  });

  Future<ClanError> failing(Object error) async {
    reply = () => throw error;
    try {
      await gateway.home();
    } on ClanFailure catch (failure) {
      return failure.error;
    }
    fail('deveria falhar');
  }

  test('lê a guerra de verdade do servidor', () async {
    reply = () =>
        jsonDecode(File('test/fixtures/clan_war.json').readAsStringSync());
    final room = await gateway.war();
    await gateway.findWar();
    await gateway.cancelWar();
    expect(calls.map((c) => c.$1), [
      'clan_war',
      'clan_war_find',
      'clan_war_cancel',
    ]);
    expect(room.free, isFalse);
    final war = room.war!;
    expect(war.result, isNull);
    expect((war.size, war.taking, war.blows, war.enough), (3, true, 30, false));
    expect((war.mine.points, war.rival.points), (120, 36));
    expect(war.mine.people.map((p) => p.me), [false, true]);
    final left = war.endsAt.difference(DateTime.now());
    expect(left.inHours, inInclusiveRange(58, 59));

    reply = () => {'gold': 100, 'searching': true, 'war': null};
    expect((await gateway.war()).searching, isTrue);
  });

  test('cada recusa do servidor tem a sua mensagem', () async {
    const codes = {
      'in_clan': ClanError.inClan,
      'no_clan': ClanError.noClan,
      'not_found': ClanError.notFound,
      'full': ClanError.full,
      'closed': ClanError.closed,
      'runes': ClanError.runes,
      'wait': ClanError.wait,
      'name': ClanError.name,
      'forbidden': ClanError.forbidden,
      'limit': ClanError.limit,
      'no_breath': ClanError.noBreath,
      'breath_full': ClanError.breathFull,
      'already': ClanError.already,
      'few': ClanError.few,
      'algo_novo': ClanError.unknown,
    };
    for (final MapEntry(:key, :value) in codes.entries) {
      expect(
        await failing(PostgrestException(message: key, code: 'PC001')),
        value,
      );
    }
    expect(
      await failing(const PostgrestException(message: '', code: '22023')),
      ClanError.invalid,
    );
    expect(
      await failing(const PostgrestException(message: '', code: 'XX000')),
      ClanError.unknown,
    );
    expect(await failing(const SocketException('')), ClanError.offline);
  });

  test('resposta estranha vira erro, e não quebra o app', () async {
    for (final odd in [
      null,
      3,
      <String, Object?>{},
      {'now': 'ontem'},
    ]) {
      reply = () => odd;
      await expectLater(
        gateway.home(),
        throwsA(
          isA<ClanFailure>().having((f) => f.error, 'erro', ClanError.unknown),
        ),
      );
    }
  });
}
