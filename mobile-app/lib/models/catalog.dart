import 'json.dart';
import 'nutrition.dart';

enum MuscleGroup {
  chest('CHEST', 'Грудь'),
  back('BACK', 'Спина'),
  legs('LEGS', 'Ноги'),
  shoulders('SHOULDERS', 'Плечи'),
  arms('ARMS', 'Руки'),
  abs('ABS', 'Пресс');

  const MuscleGroup(this.code, this.label);
  final String code;
  final String label;
}

class Product {
  Product.fromJson(Json json)
    : id = json['id'] as int,
      name = json['name'] as String,
      per100g = Macros.fromJson(json['per100g'] as Json),
      personal = json['personal'] as bool;

  final int id;
  final String name;
  final Macros per100g;
  final bool personal;
}

class Exercise {
  Exercise.fromJson(Json json)
    : id = json['id'] as int,
      name = json['name'] as String,
      muscleGroup = MuscleGroup.values.firstWhere(
        (value) => value.code == json['muscleGroup'],
      );

  final int id;
  final String name;
  final MuscleGroup muscleGroup;
}
