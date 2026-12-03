import 'json.dart';
import 'nutrition.dart';

const minimumTargetAge = 18;
const minimumEnergyActivityAge = 3;

enum ProfileSex {
  female('FEMALE', 'Женский'),
  male('MALE', 'Мужской');

  const ProfileSex(this.code, this.label);
  final String code;
  final String label;
}

enum ActivityLevel {
  sedentary('SEDENTARY', 'Низкая'),
  light('LIGHT', 'Лёгкая'),
  moderate('MODERATE', 'Умеренная'),
  high('HIGH', 'Высокая'),
  veryHigh('VERY_HIGH', 'Очень высокая');

  const ActivityLevel(this.code, this.label);
  final String code;
  final String label;
}

enum EnergyActivity {
  inactive('INACTIVE', 'Малоподвижный'),
  lowActive('LOW_ACTIVE', 'Слабоактивный'),
  active('ACTIVE', 'Активный'),
  veryActive('VERY_ACTIVE', 'Очень активный');

  const EnergyActivity(this.code, this.label);
  final String code;
  final String label;
}

enum Goal {
  lose('LOSE', 'Снижение веса'),
  maintain('MAINTAIN', 'Поддержание веса'),
  gain('GAIN', 'Набор массы');

  const Goal(this.code, this.label);
  final String code;
  final String label;
}

class Profile {
  Profile.fromJson(Json json)
    : email = json['email'] as String,
      name = json['name'] as String,
      isAdmin = json['role'] == 'ADMIN',
      age = json['age'] as int?,
      heightCm = (json['heightCm'] as num?)?.toDouble(),
      weightKg = (json['weightKg'] as num?)?.toDouble(),
      sex = _option(ProfileSex.values, (value) => value.code, json['sex']),
      activity = _option(
        ActivityLevel.values,
        (value) => value.code,
        json['activity'],
      ),
      energyActivity = _option(
        EnergyActivity.values,
        (value) => value.code,
        json['energyActivity'],
      ),
      goal = _option(Goal.values, (value) => value.code, json['goal']),
      target = json['target'] == null
          ? null
          : Macros.fromJson(json['target'] as Json),
      estimatedEnergyCalories = json['estimatedEnergyCalories'] as int?;

  final String email;
  final String name;
  final bool isAdmin;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final ProfileSex? sex;
  final ActivityLevel? activity;
  final EnergyActivity? energyActivity;
  final Goal? goal;
  final Macros? target;
  final int? estimatedEnergyCalories;

  bool get isMinor => (age ?? minimumTargetAge) < minimumTargetAge;
}

T? _option<T>(List<T> values, String Function(T) code, Object? selected) {
  return selected == null
      ? null
      : values.firstWhere((value) => code(value) == selected);
}
