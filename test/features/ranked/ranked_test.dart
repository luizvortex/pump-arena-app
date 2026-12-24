import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';

void main() {
  test('dez andares de cinco etapas', () {
    expect(Ranked.stages, hasLength(50));
    expect(Ranked.stages.last.shields, Ranked.top);
    expect(Ranked.stages[4].prize, StagePrize.floor);
    const start = Ranked();
    expect((start.floor, start.stage, start.climbed), (1, 1, 0));
    const middle = Ranked(shields: 655);
    expect((middle.floor, middle.stage, middle.next?.shields), (4, 2, 680));
    const end = Ranked(shields: Ranked.top);
    expect((end.floor, end.stage, end.climbed, end.next), (10, 5, 1, null));
  });

  test('derrota tira escudos, mas não derruba de andar nem tira prêmio', () {
    final after = const Ranked(shields: 645).after(DuelOutcome.loss);
    expect(after.shields, 625);
    expect(after.received(Ranked.stages[15]), isTrue);
    expect(after.next?.shields, 680);
    expect(const Ranked(shields: 610).after(DuelOutcome.loss).shields, 600);
    expect(const Ranked(shields: 5).after(DuelOutcome.loss).shields, 0);
  });

  test('vitória sobe até o topo; empate não muda', () {
    expect(const Ranked(shields: 580).after(DuelOutcome.win).floor, 4);
    expect(const Ranked(shields: 1990).after(DuelOutcome.win).shields, 2000);
    expect(const Ranked(shields: 90).after(DuelOutcome.draw).shields, 90);
  });

  test('a cota acaba no dia e na semana', () {
    var ranked = const Ranked(daysThisWeek: 4);
    for (var i = 0; i < Ranked.duelsPerDay; i++) {
      ranked = ranked.after(DuelOutcome.win);
    }
    expect((ranked.duelsLeft, ranked.daysThisWeek), (0, 5));
    expect(ranked.after(DuelOutcome.win).shields, ranked.shields);
    // Outro dia na mesma semana: já foram cinco.
    expect(const Ranked(daysThisWeek: 5).duelsLeft, 0);
    // O quinto dia pode ser terminado.
    expect(const Ranked(duelsToday: 2, daysThisWeek: 5).duelsLeft, 3);
  });
}
