import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/food/domain/food.dart';
import 'package:pump_arena/features/food/domain/food_labels.dart';
import 'package:pump_arena/features/food/domain/meal.dart';
import 'package:pump_arena/features/food/domain/protein_goal.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/missions/domain/routine.dart';

final noon = DateTime(2026, 12, 23, 12);

void main() {
  test('pratos da foto viram alimentos', () {
    Set<Food> seen(String name, [double confidence = 0.6]) =>
        FoodLabels.read([(name: name, confidence: confidence)]);
    expect(seen('Feijoada'), {Food.beans, Food.pork});
    expect(seen('White rice'), {Food.rice});
    expect(seen('Omelette'), {Food.egg});
    expect(seen('Beef Stroganoff'), {Food.beef});
    // Doce com nome de comida, dúvida e desconhecido não sugerem nada.
    expect(seen('Rice pudding'), isEmpty);
    expect(seen('Cheesecake'), isEmpty);
    expect(seen('Fried eggplant'), isEmpty);
    expect(seen('White rice', 0.1), isEmpty);
    expect(seen('Consommé'), isEmpty);
    // Vale o palpite mais forte que tenha alimento conhecido.
    expect(
      FoodLabels.read([
        (name: 'Fried fish', confidence: 0.25),
        (name: 'Caramel', confidence: 0.5),
        (name: 'Fried chicken', confidence: 0.3),
      ]),
      {Food.chicken},
    );
  });

  test('a lista de nomes bate com o modelo', () {
    final names = File(
      'assets/food/aiy_food_v1_labels.txt',
    ).readAsStringSync().split('\n');
    expect(names, hasLength(2024));
    expect(names.first, '__background__');
    expect(names, containsAll(['Feijoada', 'White rice', 'Churrasco']));
  });

  test('a meta segue o peso, sem exagero', () {
    int goal(int weight, int height) => ProteinGoal.suggested(
      Hunter(name: 'A', weightKg: weight, heightCm: height),
    );
    expect(goal(70, 170), 100);
    expect(goal(50, 160), 70);
    // O peso a mais não aumenta a meta sem parar.
    expect(goal(150, 170), goal(80, 170));
    expect(goal(35, 130), greaterThanOrEqualTo(ProteinGoal.min));
    expect(goal(220, 220), lessThanOrEqualTo(ProteinGoal.max));
  });

  test('a refeição soma porções e rótulo', () {
    final meal = Meal.of(noon, {Food.egg: 2, Food.beans: 1}, 20);
    expect(meal.protein, 38); // 13,3 + 4,8 + 20
    expect(meal.label, 'Ovo, Feijão, Pelo rótulo');
  });

  test('bater a meta cumpre, e apagar a refeição desfaz', () {
    Meal meal(int hour, int protein) =>
        Meal(at: DateTime(2026, 12, 23, hour), label: 'X', protein: protein);
    var day = const DayLog().addMeal(meal(8, 60), 100);
    expect(day.isDone(Habit.protein), isFalse);
    day = day.addMeal(meal(12, 40), 100);
    expect(day.xp, Habit.protein.xp);
    // Comer além da meta não rende mais.
    expect(day.addMeal(meal(20, 90), 100).xp, day.xp);
    day = day.removeMeal(DateTime(2026, 12, 23, 8), 100);
    expect(day.isDone(Habit.protein), isFalse);
    expect(day.protein, 40);
  });

  test('subir a meta e comer mais não tira a missão cumprida', () {
    Meal meal(int hour, int protein) =>
        Meal(at: DateTime(2026, 12, 23, hour), label: 'X', protein: protein);
    final day = const DayLog().addMeal(meal(8, 100), 100);
    expect(day.addMeal(meal(12, 10), 120).xp, day.xp);
  });

  test('refeições voltam iguais, e dados estragados são ignorados', () {
    final day = const DayLog().addMeal(Meal.of(noon, {Food.egg: 1}, 0), 100);
    expect(DayLog.fromJson(day.toJson()).toJson(), day.toJson());
    final broken = DayLog.fromJson({
      'meals': [
        3,
        {'at': 'ontem', 'label': 'X', 'protein': 5},
        {'at': noon.toIso8601String(), 'label': 'X', 'protein': -5},
      ],
    });
    expect(broken.meals, isEmpty);
  });

  test('a meta escolhida sobrevive a outras mudanças da rotina', () {
    final routine = const Routine().withProtein(95).addTask('Ler');
    final again = Routine.fromJson(
      routine.withBedtime(60).removeTask('Ler').toJson(),
    );
    expect(again.protein, 95);
  });
}
