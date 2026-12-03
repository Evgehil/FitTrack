import 'catalog.dart';
import 'json.dart';

class WorkoutEntry {
  WorkoutEntry.fromJson(Json json)
    : name = json['exerciseName'] as String,
      sets = json['sets'] as int,
      reps = json['reps'] as int,
      weightKg = (json['weightKg'] as num).toDouble();

  final String name;
  final int sets;
  final int reps;
  final double weightKg;
}

class Workout {
  Workout.fromJson(Json json)
    : id = json['id'] as int,
      performedAt = DateTime.parse(json['performedAt'] as String),
      entries = readJsonList(json['entries'], WorkoutEntry.fromJson);

  final int id;
  final DateTime performedAt;
  final List<WorkoutEntry> entries;
}

class ExerciseDraft {
  const ExerciseDraft(this.exercise, this.sets, this.reps, this.weightKg);

  final Exercise exercise;
  final int sets;
  final int reps;
  final double weightKg;

  Json toJson() => {
    'exerciseId': exercise.id,
    'sets': sets,
    'reps': reps,
    'weightKg': weightKg,
  };
}
