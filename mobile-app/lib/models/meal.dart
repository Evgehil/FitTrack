import 'catalog.dart';
import 'json.dart';
import 'nutrition.dart';

enum MealKind {
  breakfast('BREAKFAST', 'Завтрак'),
  lunch('LUNCH', 'Обед'),
  dinner('DINNER', 'Ужин'),
  snack('SNACK', 'Перекус');

  const MealKind(this.code, this.label);
  final String code;
  final String label;
}

class MealItem {
  MealItem.fromJson(Json json)
    : name = json['productName'] as String,
      grams = (json['grams'] as num).toDouble(),
      nutrition = Macros.fromJson(json['nutrition'] as Json);

  final String name;
  final double grams;
  final Macros nutrition;
}

class Meal {
  Meal.fromJson(Json json)
    : date = DateTime.parse(json['date'] as String),
      kind = MealKind.values.firstWhere((value) => value.code == json['type']),
      items = readJsonList(json['items'], MealItem.fromJson),
      total = Macros.fromJson(json['total'] as Json);

  final DateTime date;
  final MealKind kind;
  final List<MealItem> items;
  final Macros total;
}

class MealDay {
  MealDay.fromJson(Json json)
    : meals = readJsonList(json['meals'], Meal.fromJson),
      total = Macros.fromJson(json['total'] as Json);

  final List<Meal> meals;
  final Macros total;
}

class PortionDraft {
  const PortionDraft(this.product, this.grams);

  final Product product;
  final double grams;

  Json toJson() => {'productId': product.id, 'grams': grams};
}
