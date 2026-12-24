import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/domain/body_plan.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('o registro volta igual', () async {
    const hunter = Hunter(
      name: 'Luiz',
      age: 31,
      heightCm: 178,
      weightKg: 82,
      goal: Goal.loseWeight,
      targetWeightKg: 77,
      hunterClass: HunterClass.monk,
      avatar: Avatar(hair: HairStyle.afro, skin: 6, beard: Beard.full),
    );
    await HunterStore().save(hunter);
    final loaded = (await HunterStore().load())!;
    expect(loaded.toJson(), hunter.toJson());
    expect(loaded.avatar, hunter.avatar);
  });

  test('o corpo escolhido é salvo e o registro antigo segue masculino', () {
    const avatar = Avatar(body: BodyType.female, hair: HairStyle.braid);
    expect(Avatar.fromJson(avatar.toJson()), avatar);
    expect(Avatar.fromJson(const {'hair': 'bob'}).body, BodyType.male);
  });

  test('a barba fica guardada, mas não aparece no corpo feminino', () {
    const avatar = Avatar(beard: Beard.full);
    final female = avatar.copyWith(body: BodyType.female);
    expect(avatar.hasBeard, isTrue);
    expect(female.hasBeard, isFalse);
    expect(female.copyWith(body: BodyType.male), avatar);
  });

  test('valores estranhos no registro viram valores possíveis', () {
    final hunter = Hunter.fromJson({
      'name': 'Ana',
      'days': 99,
      'weight': -4,
      'class': 'ninja',
      'avatar': {'skin': 400, 'hair': 'verde'},
    });
    expect(hunter.daysPerWeek, Hunter.maxDays);
    expect(hunter.weightKg, Hunter.minWeight);
    expect(hunter.avatar.skin, 0);
  });

  test('o primeiro sorteio não se repete ao reabrir o app', () async {
    final first = await HunterStore().drawClass(Random(1));
    for (var seed = 2; seed < 30; seed++) {
      expect(await HunterStore().drawClass(Random(seed)), first);
    }
  });

  test('há uma troca grátis, sempre por outra classe', () async {
    final store = HunterStore();
    expect(await store.redrawForFree(Random(1)), isNull);
    final first = await store.drawClass(Random(1));
    await store.save(Hunter(name: 'Luiz', hunterClass: first.hunterClass));

    final second = (await store.redrawForFree(Random(2)))!;
    expect(second.hunterClass, isNot(first.hunterClass));
    expect(second.redraws, 1);
    expect((await store.load())!.hunterClass, second.hunterClass);

    expect(await HunterStore().redrawForFree(Random(3)), isNull);
    expect(await HunterStore().drawClass(Random(4)), second);
  });

  test('quem sorteou antes da troca existir também ganha a sua', () async {
    await SharedPreferencesAsync().setString('classe', 'monk');
    final drawn = (await HunterStore().redrawForFree(Random(1)))!;
    expect(drawn.hunterClass, isNot(HunterClass.monk));
  });

  test('a troca tem 50% de chance para cada uma das outras', () {
    final random = Random(7);
    var warriors = 0;
    for (var i = 0; i < 9000; i++) {
      final c = HunterClass.draw(random, except: HunterClass.monk);
      expect(c, isNot(HunterClass.monk));
      if (c == HunterClass.warrior) warriors++;
    }
    expect(warriors, closeTo(4500, 250));
  });

  test('as classes têm a mesma chance', () {
    final random = Random(7);
    final count = {for (final c in HunterClass.values) c: 0};
    for (var i = 0; i < 9000; i++) {
      count.update(HunterClass.draw(random), (n) => n + 1);
    }
    for (final n in count.values) {
      expect(n, closeTo(3000, 200));
    }
  });

  group('plano', () {
    test('perder peso nunca leva abaixo da faixa de referência', () {
      for (
        var height = Hunter.minHeight;
        height <= Hunter.maxHeight;
        height++
      ) {
        for (var w = Hunter.minWeight; w <= Hunter.maxWeight; w++) {
          final range = BodyPlan.targetRange(Goal.loseWeight, w, height);
          if (range == null) continue;
          expect(range.min, lessThanOrEqualTo(range.max));
          expect(
            BodyPlan.bmiOf(range.min, height),
            greaterThanOrEqualTo(BodyPlan.minBmi),
          );
          expect(range.min, greaterThanOrEqualTo(w * 0.85));
        }
      }
      expect(BodyPlan.targetRange(Goal.loseWeight, 53, 170), isNull);
    });

    test('a curva chega à meta em ritmo seguro', () {
      const hunter = Hunter(
        name: 'Ana',
        weightKg: 80,
        goal: Goal.loseWeight,
        targetWeightKg: 75,
      );
      final curve = const BodyPlan(hunter).weightCurve!;
      expect(curve.first, 80);
      expect(curve.last, 75);
      expect(curve.length - 1, 13);
      for (var i = 1; i < curve.length; i++) {
        expect(curve[i - 1] - curve[i], lessThan(0.401));
      }
    });

    test('repetições sobem no máximo 10% por semana', () {
      for (final e in Experience.values) {
        for (var d = Hunter.minDays; d <= Hunter.maxDays; d++) {
          final reps = BodyPlan(
            Hunter(name: 'Ana', experience: e, daysPerWeek: d),
          ).repsCurve;
          expect(reps, hasLength(14));
          expect(reps.last, lessThanOrEqualTo(reps.first * pow(1.1, 13)));
          expect(reps.last, greaterThan(reps.first));
        }
      }
    });
  });
}
