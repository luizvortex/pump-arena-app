import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/hunter/domain/hunter_class.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/attribute.dart';
import 'package:pump_arena/features/progress/domain/progress.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Uma quarta-feira.
final now = DateTime(2026, 12, 23, 18);

Workout workout(
  int reps, {
  int daysAgo = 0,
  int minute = 0,
  bool cleared = false,
  Exercise exercise = Exercise.pushUp,
}) => Workout(
  startedAt: DateTime(2026, 12, 23 - daysAgo, 8, minute, 0, 0, 7),
  reps: {exercise: reps},
  cleared: cleared,
);

Progress after(List<Workout> workouts) =>
    workouts.fold(const Progress(), (p, w) => p.add(w));

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('o nível segue a tabela', () {
    expect([1, 2, 3, 4].map(Progress.xpFrom), [40, 100, 170, 240]);
    expect(Progress.levelAt(0), (number: 1, xp: 0, needed: 40));
    expect(Progress.levelAt(39).number, 1);
    expect(Progress.levelAt(40), (number: 2, xp: 0, needed: 100));
    expect(Progress.levelAt(145), (number: 3, xp: 5, needed: 170));
  });

  test('repetição e andar vencido rendem XP', () {
    expect(after([workout(15)]).xp, 30);
    expect(after([workout(15, cleared: true)]).xp, 60);
  });

  test('o dia tem limite de repetições e de andares', () {
    final day = after([
      for (var i = 0; i < 5; i++) workout(30, minute: i, cleared: true),
    ]);
    // Mais a missão da semana: vencer 3 andares.
    expect(day.xp, 100 * 2 + 3 * 30 + 150);
    expect(day.totalReps, 150);
    expect(day.trained(Attribute.strength), 5);
    // No dia seguinte volta a render.
    expect(day.add(workout(10, daysAgo: -1)).xp, day.xp + 20);
  });

  test('cada exercício treina o seu atributo', () {
    final progress = after([
      workout(45),
      workout(20, minute: 1, exercise: Exercise.squat),
    ]);
    int value(Attribute a) => progress.valueOf(a, HunterClass.warrior);
    expect(value(Attribute.strength), 8 + 2);
    expect(value(Attribute.agility), 6 + 1);
    expect(value(Attribute.endurance), 7);
  });

  test('cada nível dá pontos, e não se gasta mais do que se tem', () {
    final progress = after([workout(20)]);
    expect(progress.level.number, 2);
    expect(progress.points, 3);
    expect(progress.spend({Attribute.focus: 4}).points, 3);
    expect(
      progress.spend({Attribute.focus: 4, Attribute.strength: -1}).points,
      3,
    );
    final spent = progress.spend({Attribute.focus: 2});
    expect(spent.points, 1);
    expect(
      spent.valueOf(Attribute.focus, HunterClass.warrior) -
          progress.valueOf(Attribute.focus, HunterClass.warrior),
      2,
    );
  });

  test('descanso previsto não quebra a sequência', () {
    // 3 dias por semana: até 4 dias parados entre um treino e outro.
    final rested = after([workout(5, daysAgo: 10), workout(5, daysAgo: 5)]);
    expect(rested.streak(now, daysPerWeek: 3), 2);
    expect(rested.streak(now, daysPerWeek: 4), 0);
    final broken = after([workout(5, daysAgo: 9), workout(5, daysAgo: 1)]);
    expect(broken.streak(now, daysPerWeek: 3), 1);
    // Dois treinos no mesmo dia contam um dia.
    expect(
      after([workout(5), workout(5, minute: 9)]).streak(now, daysPerWeek: 3),
      1,
    );
  });

  test('a semana começa na segunda', () {
    final progress = after([
      workout(5, daysAgo: 3), // domingo
      workout(5, daysAgo: 2), // segunda
      workout(5),
    ]);
    expect(progress.trainedThisWeek(now), {0, 2});
  });

  test('soma o dia por exercício, para o clã', () {
    final progress = after([
      workout(10),
      workout(5, minute: 9),
      workout(8, minute: 20, exercise: Exercise.squat),
      workout(30, daysAgo: 1),
    ]);
    expect(progress.countsOn(now), {Exercise.pushUp: 15, Exercise.squat: 8});
    expect(progress.countsOn(DateTime(2026, 12, 24)), isEmpty);
  });

  test('o ouro do clã soma ao saldo e volta a zero', () async {
    final store = ProgressStore();
    await store.setTowerGold(100);
    await store.setClanGold(125);
    final progress = await store.load();
    expect(progress.clanGold, 125);
    expect(progress.gold, 225);
    // Um treino novo não perde o que veio do servidor.
    expect(progress.add(workout(5)).clanGold, 125);
    await store.setClanGold(0);
    expect((await store.load()).gold, 100);
  });

  group('guardado no aparelho', () {
    test('volta igual', () async {
      final store = ProgressStore();
      await store.record(workout(45, cleared: true));
      await store.spend({Attribute.vitality: 2});
      final loaded = await ProgressStore().load();
      expect(loaded.xp, 120);
      expect(loaded.trained(Attribute.strength), 2);
      expect(loaded.spent, {Attribute.vitality: 2});
      expect(loaded.workouts.single.cleared, isTrue);
    });

    test('guardar o mesmo treino de novo não soma duas vezes', () async {
      final store = ProgressStore();
      await store.record(workout(10));
      final gain = await store.record(workout(25));
      expect(gain.before.xp, 0);
      expect(gain.after.xp, 50);
      expect(gain.levels, 1);
      expect(gain.points, 3);
      expect(gain.attributes, {Attribute.strength: 1});
      expect((await store.load()).workouts, hasLength(1));
    });

    test('gravações ao mesmo tempo não se apagam', () async {
      final store = ProgressStore();
      await Future.wait([
        for (var i = 0; i < 5; i++) store.record(workout(1, minute: i)),
      ]);
      expect((await store.load()).totalReps, 5);
    });

    test('gravações de telas diferentes não se apagam', () async {
      await Future.wait([
        ProgressStore().record(workout(20)),
        ProgressStore().log(now, (day) => day.change(Habit.water, 1)),
        ProgressStore().log(now, (day) => day.change(Habit.sleep, 1)),
      ]);
      final day = (await ProgressStore().load()).day(now);
      expect((day.count(Habit.water), day.isDone(Habit.sleep)), (1, true));
    });

    test('uma gravação com erro não prende as próximas', () async {
      final broken = ProgressStore().log(now, (_) => throw StateError('x'));
      final next = ProgressStore().record(workout(10));
      await expectLater(broken, throwsStateError);
      await next;
      await ProgressStore().record(workout(10, minute: 1));
      expect((await ProgressStore().load()).totalReps, 20);
    });

    test('mudar de fuso não tira o que já foi ganho', () async {
      // Treinos feitos onde já era o dia seguinte, a partir da segunda.
      final prefs = SharedPreferencesAsync();
      await prefs.setStringList('treinos', [
        for (final day in [14, 16, 18])
          jsonEncode({
            'at': DateTime(2026, 12, day - 1, 23, 30).millisecondsSinceEpoch,
            'day': '2026-12-$day',
            'reps': {'pushUp': 20},
            'credited': {'pushUp': 20},
            'cleared': true,
            'floor': true,
            'xp': 70,
          }),
      ]);
      final progress = await ProgressStore().load();
      // Os três andares seguem na mesma semana.
      expect(progress.xp, 3 * 70 + 150);
    });

    test('o treino leva o dia; os antigos seguem o relógio', () async {
      final prefs = SharedPreferencesAsync();
      final old = workout(10, daysAgo: 1).toJson();
      expect(old.containsKey('day'), isFalse);
      await prefs.setStringList('treinos', [jsonEncode(old)]);
      await ProgressStore().record(workout(20));
      final saved = [
        for (final line in (await prefs.getStringList('treinos'))!)
          jsonDecode(line) as Map<String, Object?>,
      ];
      expect([for (final w in saved) w['day']], [null, '2026-12-23']);
      expect(
        [for (final w in (await ProgressStore().load()).workouts) w.day.day],
        [22, 23],
      );
    });

    test('dias ilegíveis ficam guardados antes de gravar por cima', () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('dias', '{"2026-12-22":{"habi');
      final store = ProgressStore();
      await store.log(now, (day) => day.change(Habit.water, 1));
      await store.log(now, (day) => day.change(Habit.water, 1));
      expect((await store.load()).day(now).count(Habit.water), 2);
      expect(await prefs.getStringList('dias-ilegiveis'), [
        '{"2026-12-22":{"habi',
      ]);
    });

    test(
      'baixar a meta de proteína cumpre a missão; subir não desfaz',
      () async {
        await HunterStore().save(const Hunter(name: 'Ana'));
        final store = ProgressStore();
        final meal = Meal(at: now, label: 'Frango', protein: 90);
        await store.changeRoutine(now, (routine) => routine.withProtein(100));
        await store.log(now, (day) => day.addMeal(meal, 100));
        Future<bool> done() async =>
            (await store.load()).day(now).isDone(Habit.protein);
        expect(await done(), isFalse);
        await store.changeRoutine(now, (routine) => routine.withProtein(90));
        expect(await done(), isTrue);
        await store.changeRoutine(now, (routine) => routine.withProtein(120));
        expect(await done(), isTrue);
      },
    );

    test('refazer o registro com meta menor cumpre o treino do dia', () async {
      final store = ProgressStore();
      await HunterStore().save(
        const Hunter(name: 'Ana', experience: Experience.regular),
      );
      await store.record(workout(15));
      expect((await store.load()).day(now).workoutDone, isFalse);
      await HunterStore().save(const Hunter(name: 'Ana'));
      await store.checkDay(now);
      expect((await store.load()).day(now).workoutDone, isTrue);
    });

    test('uma linha estragada não perde as outras', () async {
      await ProgressStore().record(workout(10));
      final prefs = SharedPreferencesAsync();
      final saved = (await prefs.getStringList('treinos'))!;
      await prefs.setStringList('treinos', ['{quebrado', '[]', ...saved]);
      await prefs.setString('pontos', 'x');
      expect((await ProgressStore().load()).totalReps, 10);
    });
  });
}
