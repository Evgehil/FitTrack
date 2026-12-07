import 'json.dart';

class Macros {
  const Macros(this.calories, this.protein, this.fat, this.carbs);

  factory Macros.fromJson(Json json) => Macros(
    (json['calories'] as num).toDouble(),
    (json['protein'] as num).toDouble(),
    (json['fat'] as num).toDouble(),
    (json['carbs'] as num).toDouble(),
  );

  final double calories;
  final double protein;
  final double fat;
  final double carbs;
}
