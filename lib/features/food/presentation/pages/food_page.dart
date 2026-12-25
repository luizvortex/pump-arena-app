import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/day_watch.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../missions/domain/day_log.dart';
import '../../../missions/domain/habit.dart';
import '../../../missions/domain/routine.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/progress.dart';
import '../../domain/food.dart';
import '../../domain/food_camera.dart';
import '../../domain/meal.dart';
import '../../domain/protein_goal.dart';
import '../widgets/amount_stepper.dart';
import 'food_scan_page.dart';
import 'meal_page.dart';

/// Proteína do dia: meta, refeições e o registro por foto ou pela lista.
class FoodPage extends StatefulWidget {
  const FoodPage({
    super.key,
    required this.hunter,
    required this.initial,
    required this.openCamera,
    required this.onLog,
    required this.onRoutine,
    this.now = DateTime.now,
  });

  final Hunter hunter;
  final Progress initial;
  final FoodCamera Function() openCamera;
  final ValueChanged<DayLog Function(DayLog day)> onLog;
  final ValueChanged<Routine Function(Routine routine)> onRoutine;
  final DateTime Function() now;

  @override
  State<FoodPage> createState() => _FoodPageState();
}

class _FoodPageState extends State<FoodPage> {
  late Progress _progress = widget.initial;
  late final DayWatch _day;

  int get _goal => _progress.proteinGoal(widget.hunter);

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    _day = DayWatch(() => setState(() {}), now: widget.now);
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    _day.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final progress = await ProgressStore().load();
    if (mounted) setState(() => _progress = progress);
  }

  Future<void> _photo() async {
    final seen = await Navigator.of(context).push(
      MaterialPageRoute<Set<Food>>(
        builder: (_) => FoodScanPage(camera: widget.openCamera()),
      ),
    );
    if (seen != null && mounted) await _add(seen);
  }

  Future<void> _add([Set<Food>? seen]) async {
    final meal = await Navigator.of(
      context,
    ).push(MaterialPageRoute<Meal>(builder: (_) => MealPage(seen: seen)));
    if (meal == null) return;
    final goal = _goal;
    widget.onLog((day) => day.addMeal(meal, goal));
  }

  void _setGoal(int grams) => widget.onRoutine(
    (routine) => routine.withProtein(ProteinGoal.clamp(grams)),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 14, height: 1.4);
    final day = _progress.day(widget.now());
    final done = day.isDone(Habit.protein);
    final left = _goal - day.protein;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        title: Text(
          'Alimentação',
          style: text.labelLarge?.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            SurfaceCard(
              border: done ? AppColors.good : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Proteína de hoje', style: text.labelLarge),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      text: '${day.protein}',
                      style: text.displayLarge?.copyWith(fontSize: 56),
                      children: [
                        TextSpan(
                          text: ' de $_goal g',
                          style: text.bodyLarge?.copyWith(
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Meter(
                    day.protein / _goal,
                    height: 10,
                    color: done ? AppColors.good : AppColors.ice,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    done
                        ? 'Missão cumprida: +${Habit.protein.xp} XP'
                        : 'Faltam $left g · +${Habit.protein.xp} XP',
                    style: small?.copyWith(color: done ? AppColors.good : null),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _photo,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('FOTOGRAFAR O PRATO'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _add,
              child: const Text('Escolher na lista'),
            ),
            if (day.meals.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Refeições de hoje', style: text.labelLarge),
              for (final meal in day.meals) _meal(meal),
            ],
            const SizedBox(height: 24),
            SurfaceCard(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  Expanded(child: Text('Minha meta, em g', style: small)),
                  AmountStepper(
                    name: 'meta',
                    value: '$_goal',
                    onLess: _goal <= ProteinGoal.min
                        ? null
                        : () => _setGoal(_goal - ProteinGoal.step),
                    onMore: _goal >= ProteinGoal.max
                        ? null
                        : () => _setGoal(_goal + ProteinGoal.step),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sugestão para quem treina: '
              '${ProteinGoal.suggested(widget.hunter)} g. Os valores são '
              'aproximados. Se você tem doença nos rins ou segue uma dieta, '
              'use a meta do seu médico ou nutricionista.',
              style: small,
            ),
          ],
        ),
      ),
    );
  }

  Widget _meal(Meal meal) {
    final text = Theme.of(context).textTheme;
    final time = TimeOfDay.fromDateTime(meal.at);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.label,
                    style: text.labelLarge?.copyWith(fontSize: 15),
                  ),
                  Text(
                    '${'${time.hour}'.padLeft(2, '0')}:'
                    '${'${time.minute}'.padLeft(2, '0')} · '
                    '${meal.protein} g de proteína',
                    style: text.bodyLarge?.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Apagar ${meal.label}',
              onPressed: () {
                final goal = _goal;
                widget.onLog((day) => day.removeMeal(meal.at, goal));
              },
              icon: const Icon(Icons.delete_outline),
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
