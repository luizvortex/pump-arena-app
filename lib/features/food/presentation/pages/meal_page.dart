import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../domain/food.dart';
import '../../domain/meal.dart';
import '../widgets/amount_stepper.dart';

/// Monta a refeição e a devolve, ou nulo se a pessoa desistir.
class MealPage extends StatefulWidget {
  const MealPage({super.key, this.seen});

  /// O que a foto reconheceu; nulo se não houve foto.
  final Set<Food>? seen;

  @override
  State<MealPage> createState() => _MealPageState();
}

class _MealPageState extends State<MealPage> {
  static const _step = 0.5;
  static const _maxUnits = 10.0;
  static const _extraStep = 5;
  static const _maxExtra = 100;

  late final _portions = <Food, double>{
    for (final food in widget.seen ?? const <Food>{}) food: 1,
  };

  /// Gramas lidos no rótulo de algo fora da lista.
  int _extra = 0;

  int get _protein => Meal.proteinOf(_portions, _extra);

  void _set(Food food, double units) => setState(() {
    units <= 0 ? _portions.remove(food) : _portions[food] = units;
  });

  static String _number(double units) => units == units.roundToDouble()
      ? '${units.toInt()}'
      : units.toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final seen = widget.seen;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        title: Text(
          'Nova refeição',
          style: text.labelLarge?.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  Text(switch (seen) {
                    null => 'O que você comeu?',
                    Set(isEmpty: true) =>
                      'Não reconheci os alimentos desta foto. '
                          'Escolha abaixo o que tem no prato.',
                    _ =>
                      'Parece que tem isto no prato. '
                          'Confira e ajuste a quantidade.',
                  }, style: text.bodyLarge),
                  for (final MapEntry(:key, :value) in _portions.entries)
                    _portion(key, value),
                  for (final group in FoodGroup.values) ...[
                    const SizedBox(height: 20),
                    Text(group.label, style: text.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final food in Food.values)
                          if (food.group == group &&
                              !_portions.containsKey(food))
                            ActionChip(
                              avatar: const Icon(
                                Icons.add,
                                size: 18,
                                color: AppColors.ice,
                              ),
                              label: Text(food.label),
                              onPressed: () => _set(food, 1),
                            ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text('Não está na lista?', style: text.labelLarge),
                  const SizedBox(height: 8),
                  SurfaceCard(
                    padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Proteína do rótulo, em gramas',
                            style: text.bodyLarge?.copyWith(fontSize: 14),
                          ),
                        ),
                        AmountStepper(
                          name: 'proteína do rótulo',
                          value: '$_extra',
                          onLess: _extra == 0
                              ? null
                              : () => setState(() => _extra -= _extraStep),
                          onMore: _extra >= _maxExtra
                              ? null
                              : () => setState(() => _extra += _extraStep),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: ElevatedButton(
                onPressed: _protein == 0
                    ? null
                    : () => Navigator.of(
                        context,
                      ).pop(Meal.of(DateTime.now(), _portions, _extra)),
                child: Text(
                  _protein == 0
                      ? 'ESCOLHA UM ALIMENTO'
                      : 'SALVAR · $_protein G DE PROTEÍNA',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _portion(Food food, double units) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        border: AppColors.ice.withValues(alpha: 0.5),
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.label,
                    style: text.labelLarge?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '1 ${food.unit} = ${food.unitGrams} '
                    '${food == Food.milk ? 'ml' : 'g'} · '
                    '${food.protein(units).round()} g de proteína',
                    style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                  ),
                ],
              ),
            ),
            AmountStepper(
              name: food.label,
              value: _number(units),
              onLess: () => _set(food, units - _step),
              onMore: units >= _maxUnits
                  ? null
                  : () => _set(food, units + _step),
            ),
          ],
        ),
      ),
    );
  }
}
