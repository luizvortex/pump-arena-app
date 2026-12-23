import 'food.dart';

typedef Dish = ({String name, double confidence});

/// Traduz pratos reconhecidos na foto para os alimentos do app. O modelo
/// diz o nome do prato, não os ingredientes: isto só adianta a escolha.
abstract final class FoodLabels {
  /// Abaixo disto o palpite erra mais do que ajuda.
  static const minConfidence = 0.2;

  /// Pratos conhecidos por outro nome, que vencem as palavras abaixo.
  static const _dishes = <String, Set<Food>>{
    'feijoada': {Food.beans, Food.pork},
    'bife a cavalo': {Food.beef, Food.egg, Food.rice},
    'arroz con pollo': {Food.rice, Food.chicken},
    'arroz a la cubana': {Food.rice, Food.egg},
    'red beans and rice': {Food.beans, Food.rice},
    'chili con carne': {Food.groundBeef, Food.beans},
    'pork and beans': {Food.pork, Food.beans},
    'cobb salad': {Food.chicken, Food.egg},
    'churrasco': {Food.beef},
    'carne asada': {Food.beef},
    'carne a la tampiqueña': {Food.beef},
    'parmigiana': {Food.beef, Food.cheese},
    'omurice': {Food.egg, Food.rice},
    'caprese salad': {Food.whiteCheese},
    'bacalhau com natas': {Food.fish, Food.milk},
    'hamburger': {Food.groundBeef},
    'chicken fried steak': {Food.beef},
    'chicken fried bacon': {Food.pork},
    'cheesesteak': {Food.beef, Food.cheese},
    'galinhada': {Food.chicken, Food.rice},
    'picadillo': {Food.groundBeef},
    'patty': {Food.groundBeef},
    'dal makhani': {Food.lentils},
    'dal bhat': {Food.lentils, Food.rice},
    'pork tenderloin sandwich': {Food.pork},
    'tuna fish sandwich': {Food.tuna},
    'glamorgan sausage': {Food.cheese},
  };

  static final _words = <RegExp, Food>{
    RegExp(r'\b(chicken|galinha|pollo)\b'): Food.chicken,
    RegExp(r'\b(beef|steaks?)\b'): Food.beef,
    RegExp(r'\b(cheeseburger|meatballs?|meatloaf|meatcake)\b'): Food.groundBeef,
    RegExp(r'\b(pork|ham)\b'): Food.pork,
    RegExp(r'\b(fish|bacalhau|salmon|sashimi)\b'): Food.fish,
    RegExp(r'\btuna\b'): Food.tuna,
    RegExp(r'\b(sausage|bratwurst|chorizo)\b'): Food.sausage,
    RegExp(r'\b(eggs?|omelett?e?|frittata)\b'): Food.egg,
    RegExp(r'\b(cheese|cheeseburger|queijo)\b'): Food.cheese,
    RegExp(r'\b(rice|arroz|risotto)\b'): Food.rice,
    RegExp(r'\b(beans?|feijão)\b'): Food.beans,
    RegExp(r'\btofu\b'): Food.tofu,
  };

  /// Doces e massas que levam essas palavras no nome, sem ser esses pratos.
  static final _never = RegExp(
    r'\b(cake|pudding|pie|treats|cookie|jelly bean|sticky rice|stinky|'
    r'annin|floating|eggplant|dream|fries|noodles?|frozen|casserole|bolo)\b',
  );

  static Set<Food> foodsOf(String dish) {
    final name = dish.toLowerCase();
    if (_dishes[name] case final foods?) return foods;
    if (_never.hasMatch(name)) return const {};
    return {
      for (final MapEntry(:key, :value) in _words.entries)
        if (key.hasMatch(name)) value,
    };
  }

  /// Vale o prato mais provável que tenha algum alimento conhecido.
  static Set<Food> read(Iterable<Dish> dishes) {
    final sure = [
      for (final dish in dishes)
        if (dish.confidence >= minConfidence) dish,
    ]..sort((a, b) => b.confidence.compareTo(a.confidence));
    return sure
        .map((dish) => foodsOf(dish.name))
        .firstWhere((foods) => foods.isNotEmpty, orElse: () => const {});
  }
}
