enum FoodGroup {
  meat('Carnes e peixes'),
  egg('Ovos e leite'),
  plant('Grãos e outros');

  const FoodGroup(this.label);

  final String label;
}

/// Alimento com a proteína de 100 g e uma medida de casa. Os valores seguem
/// a tabela TACO e são aproximados: preparo e marca mudam o total.
enum Food {
  chicken('Frango grelhado', 32, 'filé', 100, FoodGroup.meat),
  beef('Carne bovina', 35.9, 'bife', 100, FoodGroup.meat),
  groundBeef('Carne moída', 26.7, 'colher de servir', 60, FoodGroup.meat),
  pork('Carne de porco', 35.7, 'fatia', 80, FoodGroup.meat),
  fish('Peixe', 26.6, 'filé', 100, FoodGroup.meat),
  tuna('Atum em lata', 26.2, 'lata', 120, FoodGroup.meat),
  sausage('Linguiça', 23.2, 'gomo', 60, FoodGroup.meat),
  egg('Ovo', 13.3, 'ovo', 50, FoodGroup.egg),
  cheese('Queijo', 22.6, 'fatia', 20, FoodGroup.egg),
  whiteCheese('Queijo branco', 17.4, 'fatia', 30, FoodGroup.egg),
  milk('Leite', 3.2, 'copo', 200, FoodGroup.egg),
  yogurt('Iogurte natural', 4.1, 'pote', 170, FoodGroup.egg),
  beans('Feijão', 4.8, 'concha', 100, FoodGroup.plant),
  lentils('Lentilha', 6.3, 'concha', 100, FoodGroup.plant),
  rice('Arroz', 2.5, 'colher de servir', 50, FoodGroup.plant),
  bread('Pão francês', 8, 'pão', 50, FoodGroup.plant),
  oats('Aveia', 13.9, 'colher de sopa', 15, FoodGroup.plant),
  peanuts('Amendoim', 22.5, 'punhado', 30, FoodGroup.plant),
  tofu('Tofu', 6.6, 'fatia', 80, FoodGroup.plant);

  const Food(this.label, this.per100g, this.unit, this.unitGrams, this.group);

  final String label;
  final double per100g;
  final String unit;
  final int unitGrams;
  final FoodGroup group;

  double protein(double units) => per100g * unitGrams * units / 100;
}
