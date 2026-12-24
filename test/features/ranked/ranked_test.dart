import 'package:flutter_test/flutter_test.dart';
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
      'today': 0,
      'days': 5,
      'left': 0,
      'gold': 50,
    });
    expect((ranked.runes, ranked.best, ranked.gold), (40, 60, 50));
    expect((ranked.duelsLeft, ranked.weekOver), (0, true));
    expect(const Ranked(duelsToday: 5, duelsLeft: 0).weekOver, isFalse);
  });
}
