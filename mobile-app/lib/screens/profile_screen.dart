import 'package:flutter/material.dart';

import 'catalog_screens.dart';
import '../models/profile.dart';
import '../state/session.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.session});

  final SessionController session;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _age;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  ProfileSex? _sex;
  ActivityLevel? _activity;
  EnergyActivity? _energyActivity;
  Goal? _goal;
  bool _busy = false;

  Profile get _profile => widget.session.profile!;

  @override
  void initState() {
    super.initState();
    final profile = _profile;
    _name = TextEditingController(text: profile.name);
    _age = TextEditingController(text: profile.age?.toString());
    _height = TextEditingController(text: decimalInput(profile.heightCm));
    _weight = TextEditingController(text: decimalInput(profile.weightKg));
    _sex = profile.sex;
    _activity = profile.activity;
    _energyActivity = profile.energyActivity;
    _goal = profile.goal;
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final age = int.parse(_age.text.trim());
      await widget.session.updateProfile({
        'name': _name.text.trim(),
        'age': age,
        'heightCm': decimal(_height.text),
        'weightKg': decimal(_weight.text),
        'sex': _sex?.code,
        if (age >= minimumTargetAge) ...{
          'activity': _activity?.code,
          'goal': _goal?.code,
        } else if (age >= minimumEnergyActivityAge)
          'energyActivity': _energyActivity?.code,
      });
      if (mounted) notify(context, 'Профиль сохранён');
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _busy = true);
    try {
      await widget.session.logout();
    } catch (error) {
      if (mounted) notify(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Form(
      key: _form,
      child: FormList([
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text(profile.name),
          subtitle: Text(profile.email),
        ),
        if (profile.target case final target?) ...[
          const SectionTitle('Суточная норма'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: MacrosRow(target),
            ),
          ),
        ],
        if (profile.estimatedEnergyCalories case final estimate?) ...[
          const SectionTitle('Ориентировочная потребность в энергии'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('$estimate ккал/сутки'),
            ),
          ),
        ],
        TextFormField(
          controller: _name,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Имя'),
          validator: (value) => value!.trim().isEmpty ? 'Введите имя' : null,
        ),
        NumberField(
          controller: _age,
          label: 'Возраст, лет',
          min: 1,
          max: 100,
          integer: true,
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _age,
          builder: (context, value, child) {
            final age = int.tryParse(value.text.trim());
            final isMinor = age != null && age < minimumTargetAge;
            final isYoungChild = age != null && age < minimumEnergyActivityAge;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (isMinor)
                  const Text(
                    'Данные ниже можно заполнить для оценки потребности в энергии.',
                  ),
                NumberField(
                  controller: _height,
                  label: isYoungChild ? 'Рост или длина тела, см' : 'Рост, см',
                  min: isMinor ? 45 : 100,
                  max: 250,
                  optional: isMinor,
                ),
                NumberField(
                  controller: _weight,
                  label: 'Вес, кг',
                  min: isMinor ? 3 : 30,
                  max: 350,
                  optional: isMinor,
                ),
                ChoiceField(
                  label: 'Пол',
                  value: _sex,
                  values: ProfileSex.values,
                  text: (value) => value.label,
                  onChanged: (value) => _sex = value,
                  optional: isMinor,
                ),
                if (!isMinor) ...[
                  ChoiceField(
                    label: 'Уровень активности',
                    value: _activity,
                    values: ActivityLevel.values,
                    text: (value) => value.label,
                    onChanged: (value) => _activity = value,
                  ),
                  ChoiceField(
                    label: 'Цель',
                    value: _goal,
                    values: Goal.values,
                    text: (value) => value.label,
                    onChanged: (value) => _goal = value,
                  ),
                ] else if (!isYoungChild)
                  ChoiceField(
                    label: 'Уровень активности',
                    value: _energyActivity,
                    values: EnergyActivity.values,
                    text: (value) => value.label,
                    onChanged: (value) => _energyActivity = value,
                    optional: true,
                  ),
              ],
            );
          },
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Сохранить профиль'),
        ),
        if (profile.isAdmin)
          OutlinedButton.icon(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: const Text('Управление справочниками'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminScreen(api: widget.session.api),
              ),
            ),
          ),
        TextButton.icon(
          onPressed: _busy ? null : _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Выйти из аккаунта'),
        ),
      ]),
    );
  }
}
