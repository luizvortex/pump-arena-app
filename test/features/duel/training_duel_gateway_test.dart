import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/duel/data/training_duel_gateway.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';

void main() {
  const card = DuelCard(name: 'Luiz');

  TrainingDuelGateway gateway(WidgetTester tester, int seed) =>
      TrainingDuelGateway(
        random: Random(seed),
        now: tester.binding.clock.now,
        myRecord: const DuelRecord(rating: 1200),
      );

  Future<Duel> find(
    WidgetTester tester,
    TrainingDuelGateway gateway, [
    Exercise exercise = Exercise.pushUp,
  ]) async {
    Duel? duel;
    gateway.find(exercise, card).then((d) => duel = d).ignore();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(duel, isNull);
    await tester.pump(const Duration(milliseconds: 2200));
    return duel!;
  }

  testWidgets('acha rivais variados e próximos do meu nível', (tester) async {
    final bodies = <BodyType>{};
    final names = <String>{};
    for (var seed = 0; seed < 20; seed++) {
      final duel = await find(tester, gateway(tester, seed));
      expect(duel.training, isTrue);
      expect(duel.me.card.name, 'Luiz');
      expect(duel.me.rating, 1200);
      expect(duel.rival.rating, inInclusiveRange(1120, 1280));
      expect(duel.startsAt.isAfter(tester.binding.clock.now()), isTrue);
      bodies.add(duel.rival.card.avatar.body);
      names.add(duel.rival.card.name);
    }
    expect(bodies, BodyType.values.toSet());
    expect(names.length, greaterThan(5));
  });

  testWidgets('sair da fila devolve nulo e não deixa a busca viva', (
    tester,
  ) async {
    final training = gateway(tester, 1);
    final found = training.find(Exercise.squat, card);
    await tester.pump(const Duration(seconds: 1));
    await training.leave();
    expect(await found, isNull);
    await training.leave();
    // Buscar de novo encerra a busca anterior.
    final first = training.find(Exercise.squat, card);
    final second = training.find(Exercise.squat, card);
    expect(await first, isNull);
    await tester.pump(const Duration(seconds: 5));
    expect(await second, isNotNull);
  });

  testWidgets('ritmo humano, que só cresce e cai com o cansaço', (
    tester,
  ) async {
    for (final exercise in Exercise.values) {
      var early = 0, late = 0;
      for (var seed = 0; seed < 15; seed++) {
        final training = gateway(tester, seed);
        final duel = await find(tester, training, exercise);
        expect((await training.report(duel, 0)).rival, 0);
        await tester.pump(duel.startsAt.difference(tester.binding.clock.now()));
        var last = 0;
        var half = 0;
        for (var s = 1; s <= 60; s++) {
          await tester.pump(const Duration(seconds: 1));
          final score = await training.report(duel, 7);
          expect(score.mine, 7);
          expect(score.rival - last, inInclusiveRange(0, 1));
          last = score.rival;
          if (s == 30) half = last;
        }
        expect(last, inInclusiveRange(16, 34));
        early += half;
        late += last - half;
        // O resultado bate com o que estava na tela.
        expect((await training.finish(duel, last)).score.rival, last);
      }
      expect(late, lessThan(early));
    }
  });

  testWidgets('resultado não mexe nos pontos', (tester) async {
    final training = gateway(tester, 3);
    final duel = await find(tester, training);
    final rival = (await training.finish(duel, 0)).score.rival;
    for (final (reps, outcome) in [
      (rival + 1, DuelOutcome.win),
      (rival, DuelOutcome.draw),
      (rival - 1, DuelOutcome.loss),
    ]) {
      final result = await training.finish(duel, reps);
      expect(result.outcome, outcome);
      expect(result.change, 0);
      expect(result.rating, 1200);
    }
  });
}
