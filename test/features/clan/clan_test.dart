import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/clan/domain/clan.dart';
import 'package:pump_arena/features/clan/domain/clan_day.dart';
import 'package:pump_arena/features/clan/domain/clan_gateway.dart';
import 'package:pump_arena/features/clan/domain/clan_hall.dart';
import 'package:pump_arena/features/clan/domain/clan_war.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';
import 'package:pump_arena/features/clan/presentation/clan_words.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';

import '../../fake_clans.dart';

/// Uma resposta de verdade do servidor.
Map<String, Object?> sample() =>
    jsonDecode(File('test/fixtures/clan_home.json').readAsStringSync())
        as Map<String, Object?>;

final now = DateTime(2026, 12, 24, 19);

void main() {
  test('lê a resposta de verdade do servidor', () {
    final home = ClanHome.fromJson(sample(), now);
    final clan = home.clan!;
    expect(home.gold, 250);
    expect(home.waitUntil, isNull);
    expect(home.me!.role, ClanRole.leader);
    expect(home.me!.giftsLeft, 3);
    expect(home.me!.askAt, now.add(const Duration(seconds: 27000)));
    expect(clan.brief.name, 'Lobos do Norte');
    expect(clan.brief.tag, '#AW33Z9');
    expect(clan.brief.entry, ClanEntry.request);
    expect(clan.brief.minRunes, 200);
    expect(clan.members, hasLength(8));
    expect(clan.members.first.role, ClanRole.leader);
    expect(clan.requests.map((r) => r.card.name), ['Malu', 'Gui']);
    expect(clan.rift.defeated, isTrue);
    expect(clan.rift.boss, 5);
    expect(clan.rift.blows, 192);
    expect(clan.toNext, (now: 0, needed: 12));
    expect(clan.asks.first.mine, isTrue);
    expect(clan.asks.last.want, 2);
    expect(clan.wall, hasLength(18));
    expect(clan.wall.first.member, isNull);
    expect(clan.wall.take(9).map(wallText), [
      'Igor saiu do clã',
      'Vitória!',
      'Caio doou fôlego',
      'Marco de 100% da Fenda alcançado',
      'Marco de 70% da Fenda alcançado',
      'Marco de 40% da Fenda alcançado',
      'Léo agora é Capitão',
      'Bia agora é Vice-Mestre',
      'Bia agora é Capitão',
    ]);
    expect(agoText(clan.wall.first.ago), 'há 5 min');
  });

  test('o que este app ainda não conhece não derruba a tela', () {
    final json = sample();
    final clan = json['clan']! as Map<String, Object?>;
    clan['entry'] = 'secreto';
    clan['novidade'] = 1;
    ((clan['members']! as List).first as Map)['role'] = 'rei';
    final wall = clan['wall']! as List;
    (wall[0] as Map)['kind'] = 'festa';
    (wall[1] as Map)['value'] = 99;
    // Conta apagada.
    (wall[2] as Map)
      ..['kind'] = 'left'
      ..['who'] = null;
    final read = ClanHome.fromJson(json, now).clan!;
    expect(read.members.first.role, ClanRole.hunter);
    expect(read.wall, hasLength(17));
    expect(read.wall.take(2).map(wallText), ['…', 'Um Caçador saiu do clã']);
  });

  test('os poderes de cada cargo', () {
    expect(
      [
        for (final role in ClanRole.values)
          (role.name, role.canEdit, role.canAnswer),
      ],
      [
        ('leader', true, true),
        ('vice', true, true),
        ('captain', false, true),
        ('hunter', false, false),
      ],
    );
    // Cada um só mexe em quem está abaixo.
    for (final role in ClanRole.values) {
      expect(role.canKick(role), isFalse);
      expect(role.canPromote(role), isFalse);
      expect(role.canKick(ClanRole.leader), isFalse);
    }
    expect(ClanRole.captain.canPromote(ClanRole.hunter), isFalse);
    expect(ClanRole.vice.canPromote(ClanRole.captain), isFalse);
  });

  test('a experiência dentro do nível', () {
    Clan at(int level, int xp) => Clan(
      brief: ClanBrief(id: '', tag: '', name: '', level: level),
      rift: ClanRift(endsAt: now),
      xp: xp,
    );
    expect(at(1, 0).toNext, (now: 0, needed: 6));
    expect(at(2, 6).toNext, (now: 0, needed: 12));
    expect(at(3, 25).toNext, (now: 7, needed: 18));
    expect(at(ClanBrief.maxLevel, 9999).toNext, isNull);
  });

  test('o nome segue a regra do servidor', () {
    expect(ClanDraft.problemWith(' ab '), contains('3'));
    expect(ClanDraft.problemWith('a' * 17), contains('16'));
    expect(ClanDraft.problemWith('Lobo_1'), isNotNull);
    expect(ClanDraft.problemWith('Clã do Pé-1'), isNull);
    expect(ClanDraft.problemWith('ÀÖØöøÿ'), isNull);
    // Recusados aqui, para não voltarem do servidor como se fossem ofensa.
    for (final name in [
      'Łódź Fit',
      'Œuvre',
      'Тигры',
      '５人組',
      'Čeští',
      'A×B÷C',
    ]) {
      expect(
        ClanDraft.problemWith(name),
        startsWith('Só letras'),
        reason: name,
      );
    }
    expect(ClanDraft.problemWith('---'), contains('3'));
    expect(ClanDraft.tidy('  Lobos   da  Noite '), 'Lobos da Noite');
  });

  test('textos de tempo e número', () {
    expect(
      leftText(const Duration(days: 2, hours: 14, minutes: 3)),
      '2 d 14 h',
    );
    expect(leftText(const Duration(hours: 3, minutes: 12)), '3 h 12 min');
    expect(leftText(const Duration(minutes: 12, seconds: 4)), '12:04');
    expect(leftText(const Duration(milliseconds: 1)), '0:01');
    expect(grouped(5760), '5.760');
    expect(grouped(120), '120');
    expect(grouped(1234567), '1.234.567');
  });

  group('a situação no aparelho', () {
    late FakeClans server;
    late List<int> gold;
    late ClanHall hall;
    final card = people[3].card;
    setUp(() {
      server = FakeClans(inClan());
      gold = [];
      hall = ClanHall(server, onGold: gold.add);
    });
    tearDown(() => hall.dispose());

    test('abre, manda os golpes e não repete', () async {
      const reps = {Exercise.squat: 10};
      await hall.open(card, reps);
      expect(server.calls, ['home', 'strike', 'war']);
      expect(gold.last, 125);
      await hall.open(card, reps);
      expect(server.count('strike'), 1);
      await hall.open(card, const {Exercise.squat: 12});
      expect(server.count('strike'), 2);
    });

    test('a guerra traz o ouro, e some ao sair do clã', () async {
      server.warRoom = warring(result: WarResult.won);
      await hall.refresh();
      await hall.refreshWar();
      expect(hall.war!.war!.result!.gold, 100);
      expect(gold.last, 325);
      server.effects['leave'] = () => const ClanHome();
      await hall.act((gateway) => gateway.leave());
      expect(hall.war, isNull);
    });

    test('se outro já começou a guerra, mostra a de agora', () async {
      await hall.refresh();
      server
        ..errors['findWar'] = ClanError.already
        ..warRoom = warring();
      expect(await hall.actOnWar((g) => g.findWar()), ClanError.already);
      expect(hall.war!.war, isNotNull);
      expect(hall.busy, isFalse);
    });

    test('a resposta da guerra para a conta anterior é ignorada', () async {
      final gate = server.gate = Completer();
      final pending = [hall.refreshWar(), hall.actOnWar((g) => g.findWar())];
      await pumpEventQueue();
      hall.forget();
      server.gate = null;
      gate.complete();
      await Future.wait(pending);
      expect(hall.war, isNull);
      expect(gold, [0]);
    });

    test('a mesma quantidade no dia seguinte vai de novo', () async {
      const reps = {Exercise.pushUp: 30};
      var now = DateTime.utc(2027, 1, 4, 20);
      final hall = ClanHall(server, onGold: gold.add, now: () => now);
      addTearDown(hall.dispose);
      await hall.strike(reps);
      // 23:59 em Brasília: ainda é o mesmo dia.
      now = DateTime.utc(2027, 1, 5, 2, 59);
      await hall.strike(reps);
      expect(server.count('strike'), 1);
      now = DateTime.utc(2027, 1, 5, 3);
      await hall.strike(reps);
      expect(server.count('strike'), 2);
    });

    test('ao trocar de conta nada da anterior fica', () async {
      await hall.refresh();
      expect(hall.home!.clan, isNotNull);
      hall.forget();
      expect(hall.home, isNull);
      expect(gold.last, 0);
      // Sem internet, a conta nova não vê o clã da outra.
      server.error = ClanError.offline;
      await hall.refresh();
      expect(hall.home, isNull);
    });

    test('resposta para a conta anterior é ignorada', () async {
      final gate = server.gate = Completer();
      final pending = [
        hall.act((gateway) => gateway.join('lobos', card)),
        hall.strike(const {Exercise.squat: 10}),
      ];
      await pumpEventQueue();
      hall.forget();
      expect(hall.busy, isFalse);
      server.gate = null;
      gate.complete();
      await Future.wait(pending);
      expect(hall.home, isNull);
      expect(gold, [0]);
    });

    test('sem clã, não manda nada ao abrir', () async {
      server.state = const ClanHome();
      await hall.open(card, const {Exercise.squat: 10});
      expect(server.calls, ['home']);
    });

    test('quem entra em um clã manda o dia de novo', () async {
      const reps = {Exercise.squat: 10};
      server
        ..state = const ClanHome()
        ..errors['strike'] = ClanError.noClan;
      await hall.strike(reps);
      await hall.strike(reps);
      expect(server.count('strike'), 1);
      server
        ..errors.clear()
        ..effects['join'] = inClan;
      await hall.act((gateway) => gateway.join('lobos', card));
      await hall.strike(reps);
      expect(server.count('strike'), 2);
    });

    test('sem internet mantém o que sabia; sem conta apaga', () async {
      await hall.refresh();
      server.error = ClanError.offline;
      await hall.refresh();
      expect(hall.home, isNotNull);
      expect(hall.error, ClanError.offline);
      expect(gold.last, 125);
      server.error = ClanError.signedOut;
      await hall.strike(const {Exercise.squat: 1});
      expect(hall.home, isNull);
      expect(gold.last, 0);
    });

    test('uma ação por vez, e a recusa atualiza a tela', () async {
      await hall.refresh();
      server.errors['kick'] = ClanError.noClan;
      server.effects['home'] = () => const ClanHome();
      final first = hall.act((gateway) => gateway.kick('tome'));
      expect(hall.busy, isTrue);
      expect(await hall.act((gateway) => gateway.leave()), isNull);
      expect(server.count('leave'), 0);
      expect(await first, ClanError.noClan);
      expect(hall.busy, isFalse);
      expect(hall.home!.clan, isNull);
    });
  });

  test('o dia do clã é o de Brasília, qualquer que seja o fuso', () {
    // Segunda, 22:50 e 23:10 em Manaus: 23:50 e 0:10 em Brasília.
    final before = DateTime.utc(2027, 1, 5, 2, 50);
    final after = DateTime.utc(2027, 1, 5, 3, 10);
    expect(clanDay(before), DateTime.utc(2027, 1, 4));
    expect(clanDay(after), DateTime.utc(2027, 1, 5));
    final workouts = [
      Workout(
        startedAt: DateTime.utc(2027, 1, 4, 23),
        reps: const {Exercise.pushUp: 40},
      ),
      Workout(startedAt: before, reps: const {Exercise.pushUp: 5}),
      Workout(startedAt: after, reps: const {Exercise.squat: 7}),
    ];
    expect(clanReps(workouts, before), {Exercise.pushUp: 45});
    expect(clanReps(workouts, after.toLocal()), {Exercise.squat: 7});
  });

  test('o brasão vai com as sete peças', () {
    expect(
      const ClanDraft(name: 'Abc', crest: Crest()).toJson()['crest'],
      hasLength(7),
    );
  });
}
