import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/day_watch.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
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
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.4);
    final day = _progress.day(widget.now());
    final done = day.isDone(Habit.protein);
    final left = _goal - day.protein;
    final color = done ? AppColors.good : AppColors.ice;
    return GamePage(
      title: 'Alimentação',
      trailing: GoldChip(_progress.gold),
      action: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 82,
            child: GameTile(
              icon: const Icon(
                Icons.format_list_bulleted,
                color: AppColors.ice,
                size: 28,
              ),
              label: 'Lista',
              onTap: _add,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GameButton(
              title: 'FOTOGRAFAR',
              detail: 'O prato',
              onTap: _photo,
            ),
          ),
        ],
      ),
      children: [
        Text(
          'PROTEÍNA DE HOJE',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            fontSize: 13,
            letterSpacing: 3,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: '${day.protein}',
              style: text.displayLarge?.copyWith(fontSize: 84),
              children: [
                TextSpan(
                  text: ' / $_goal g',
                  style: text.displayLarge?.copyWith(
                    fontSize: 32,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          border: done ? AppColors.good : AppColors.line,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Meter(day.protein / _goal, height: 12, color: color),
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
        if (day.meals.isNotEmpty) ...[
          SectionTitle(
            'Refeições',
            trailing: Text('${day.meals.length} hoje', style: small),
          ),
          for (final meal in day.meals) _meal(meal),
        ],
        const SizedBox(height: 10),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Minha meta',
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                    Text('Em gramas por dia', style: small),
                  ],
                ),
              ),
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
    );
  }

  Widget _meal(Meal meal) {
    final text = Theme.of(context).textTheme;
    final time = TimeOfDay.fromDateTime(meal.at);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            const IconTile(Icons.restaurant),
            const SizedBox(width: 12),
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
                    '${'${time.minute}'.padLeft(2, '0')}',
                    style: text.bodyLarge?.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${meal.protein} g',
              semanticsLabel: '${meal.protein} g de proteína',
              style: text.labelLarge?.copyWith(
                fontSize: 15,
                color: AppColors.ice,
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
