import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/heat_meter.dart';
import 'package:pump_arena/features/pose/domain/rep_counter.dart';

void main() {
  late HeatMeter heat;
  late Duration now;

  setUp(() {
    heat = HeatMeter();
    now = Duration.zero;
  });

  void rep(double minAngle, {int afterSeconds = 2}) {
    now += Duration(seconds: afterSeconds);
    heat.register(
      RepEvent(
        number: 1,
        minAngle: minAngle,
        duration: const Duration(seconds: 2),
      ),
      now,
    );
  }

  test('começa apagado e flexão rasa não acende', () {
    expect(heat.intensityAt(now), 0);
    rep(88);
    expect(heat.levelAt(now), HeatLevel.cold);
    expect(heat.intensityAt(now), 0);
  });

  test('cresce com flexões fundas seguidas até a fúria', () {
    final levels = <HeatLevel>[];
    var last = 0.0;
    for (var i = 0; i < 6; i++) {
      rep(75);
      expect(heat.intensityAt(now), greaterThan(last));
      last = heat.intensityAt(now);
      levels.add(heat.levelAt(now));
    }
    expect(last, 1);
    expect(levels, [
      HeatLevel.warm,
      HeatLevel.warm,
      HeatLevel.burning,
      HeatLevel.burning,
      HeatLevel.burning,
      HeatLevel.fury,
    ]);
  });

  test('flexão rasa corta o fogo pela metade', () {
    for (var i = 0; i < 6; i++) {
      rep(75);
    }
    rep(88);
    expect(heat.intensityAt(now), 0.5);
    expect(heat.levelAt(now), HeatLevel.cold);
  });

  test('parar apaga, e a sequência recomeça do zero', () {
    for (var i = 0; i < 6; i++) {
      rep(75);
    }
    now += HeatMeter.holdTime + HeatMeter.fadeTime;
    expect(heat.intensityAt(now), 0);
    rep(75, afterSeconds: 1);
    expect(heat.levelAt(now), HeatLevel.warm);
  });
}
