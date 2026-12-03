import 'json.dart';
import 'meal.dart';
import 'nutrition.dart';
import 'workout.dart';

class Dashboard {
  Dashboard.fromJson(Json json)
    : consumed = Macros.fromJson(json['consumed'] as Json),
      target = json['target'] == null
          ? null
          : Macros.fromJson(json['target'] as Json),
      estimatedEnergyCalories = json['estimatedEnergyCalories'] as int?,
      recentMeals = readJsonList(json['recentMeals'], Meal.fromJson),
      recentWorkouts = readJsonList(json['recentWorkouts'], Workout.fromJson);

  final Macros consumed;
  final Macros? target;
  final int? estimatedEnergyCalories;
  final List<Meal> recentMeals;
  final List<Workout> recentWorkouts;
}
