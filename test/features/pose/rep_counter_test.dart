import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/rep_counter.dart';

void main() {
  late RepCounter counter;
  late int now;

  setUp(() {
    counter = RepCounter(Exercise.pushUp);
    now = 0;
  });

  List<RepEvent> feed(List<double> angles, {int stepMs = 300}) => [
    for (final a in angles)
      ?counter.update(a, Duration(milliseconds: now += stepMs)),
  ];

  test('conta um ciclo completo', () {
    final events = feed([170, 120, 80, 120, 170]);
    expect(events.single.number, 1);
    expect(events.single.minAngle, 80);
    expect(events.single.duration, const Duration(milliseconds: 1200));
  });

  test('amplitude vai de 0 no limite a 1 na descida máxima', () {
    final limits = Exercise.pushUp.thresholds;
    expect(limits.amplitude(120), 0);
    expect(limits.amplitude(90), 0);
    expect(limits.amplitude(77.5), 0.5);
    expect(limits.amplitude(65), 1);
    expect(limits.amplitude(50), 1);
    expect(feed([170, 77.5, 170]).single.amplitude, 0.5);
  });

  test('não conta descida incompleta', () {
    expect(feed([170, 120, 95, 120, 170]), isEmpty);
  });

  test('não conta subida incompleta', () {
    expect(feed([170, 80, 150, 80, 150]), isEmpty);
  });

  test('quem começa embaixo só conta depois de estender', () {
    expect(feed([70, 170]), isEmpty);
    expect(feed([80, 170]), hasLength(1));
  });

  test('tremor em torno do limiar não conta em dobro', () {
    expect(feed([170, 88, 92, 88, 92, 158, 162, 158, 162]), hasLength(1));
  });

  test('ignora ciclo rápido demais', () {
    expect(feed([170, 80, 170], stepMs: 50), isEmpty);
  });

  test('interromper descarta a repetição em andamento e mantém o total', () {
    feed([170, 80, 170, 80]);
    counter.interrupt();
    expect(feed([170]), isEmpty);
    expect(counter.reps, 1);
  });
}
