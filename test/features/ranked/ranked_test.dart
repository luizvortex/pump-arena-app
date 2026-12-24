import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/ranked/domain/breath.dart';
import 'package:pump_arena/features/ranked/domain/ranked.dart';

void main() {
  test('dez andares de cinco etapas', () {
    expect(Ranked.stages, hasLength(50));
    expect(Ranked.stages.last.runes, Ranked.top);
    expect(Ranked.stages[4].prize, StagePrize.floor);
    const start = Ranked();
    expect((start.floor, start.stage, start.climbed), (1, 1, 0));
    const middle = Ranked(runes: 655);
    expect((middle.floor, middle.stage, middle.next?.runes), (4, 2, 680));
    const end = Ranked(runes: Ranked.top);
    expect((end.floor, end.stage, end.climbed, end.next), (10, 5, 1, null));
  });

  test('prêmio recebido não volta atrás', () {
    const after = Ranked(runes: 625, best: 645);
    expect(after.received(Ranked.stages[15]), isTrue);
    expect(after.next?.runes, 680);
  });

  test('lê a resposta do servidor', () {
    final ranked = Ranked.fromJson(const {
      'runes': 40,
      'best': 60,
      'wins': 3,
      'losses': 2,
      'draws': 1,
      'gold': 50,
    });
    expect((ranked.runes, ranked.best, ranked.gold), (40, 60, 50));
    expect((ranked.wins, ranked.losses, ranked.draws), (3, 2, 1));
  });

  test('o fôlego volta um a cada 15 minutos', () {
    final start = DateTime(2027, 1, 4, 12);
    final breath = Breath(start.add(const Duration(minutes: 75)));
    (int, Duration?) at(int seconds) {
      final now = start.add(Duration(seconds: seconds));
      return (breath.left(now), breath.next(now));
    }

    expect(at(0), (0, const Duration(minutes: 15)));
    expect(at(899), (0, const Duration(seconds: 1)));
    expect(at(900), (1, const Duration(minutes: 15)));
    expect(at(1800 + 60), (2, const Duration(minutes: 14)));
    expect(at(4500), (5, null));
    expect(at(99999), (5, null));
    expect(const Breath().left(start), Breath.max);
  });
}
