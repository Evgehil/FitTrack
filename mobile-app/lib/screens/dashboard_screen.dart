import 'package:flutter/material.dart';

import '../models/dashboard.dart';
import '../models/nutrition.dart';
import '../state/session.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.session,
    required this.openMeals,
    required this.openWorkouts,
    required this.openProfile,
  });

  final SessionController session;
  final VoidCallback openMeals;
  final VoidCallback openWorkouts;
  final VoidCallback openProfile;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Dashboard> _dashboard = widget.session.api.dashboard(
    DateTime.now(),
  );

  void _reload() {
    final dashboard = widget.session.api.dashboard(DateTime.now());
    setState(() {
      _dashboard = dashboard;
    });
  }

  @override
  Widget build(BuildContext context) => LoadView<Dashboard>(
    future: _dashboard,
    retry: _reload,
    builder: (dashboard) => ContentList([
      SectionTitle('Привет, ${widget.session.profile!.name}'),
      _DailyProgress(
        consumed: dashboard.consumed,
        target: dashboard.target,
        estimatedEnergyCalories: dashboard.estimatedEnergyCalories,
        isMinor: widget.session.profile!.isMinor,
        openProfile: widget.openProfile,
      ),
      const SectionTitle('КБЖУ за сегодня'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: MacrosRow(dashboard.consumed),
        ),
      ),
      const SectionTitle('Последние приёмы пищи'),
      if (dashboard.recentMeals.isEmpty)
        const ListTile(title: Text('Приёмов пищи пока нет')),
      for (final meal in dashboard.recentMeals)
        Card(
          child: ListTile(
            leading: const Icon(Icons.restaurant_outlined),
            title: Text(meal.kind.label),
            subtitle: Text(compactDate(context, meal.date)),
            trailing: Text('${amount(meal.total.calories)} ккал'),
            onTap: widget.openMeals,
          ),
        ),
      const SectionTitle('Последние тренировки'),
      if (dashboard.recentWorkouts.isEmpty)
        const ListTile(title: Text('Тренировок пока нет')),
      for (final workout in dashboard.recentWorkouts)
        Card(
          child: ListTile(
            leading: const Icon(Icons.fitness_center),
            title: Text(workoutTime(context, workout.performedAt)),
            subtitle: Text(
              workout.entries.map((entry) => entry.name).join(', '),
              maxLines: 2,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: widget.openWorkouts,
          ),
        ),
    ]),
  );
}

class _DailyProgress extends StatelessWidget {
  const _DailyProgress({
    required this.consumed,
    required this.target,
    required this.estimatedEnergyCalories,
    required this.isMinor,
    required this.openProfile,
  });

  final Macros consumed;
  final Macros? target;
  final int? estimatedEnergyCalories;
  final bool isMinor;
  final VoidCallback openProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ratio = target == null ? 0.0 : consumed.calories / target!.calories;
    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 76,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: ratio.clamp(0, 1).toDouble(),
                    strokeWidth: 7,
                    backgroundColor: colors.surface,
                  ),
                  Center(
                    child: target == null
                        ? Icon(
                            Icons.bolt_outlined,
                            color: colors.onPrimaryContainer,
                          )
                        : Text(
                            '${(ratio * 100).round()}%',
                            style: theme.textTheme.titleMedium,
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Калории сегодня', style: theme.textTheme.titleMedium),
                  Text(
                    target == null
                        ? '${amount(consumed.calories)} ккал'
                        : '${amount(consumed.calories)} из ${amount(target!.calories)} ккал',
                  ),
                  if (estimatedEnergyCalories case final estimate?) ...[
                    const SizedBox(height: 8),
                    const Text('Ориентировочная потребность в энергии'),
                    Text('$estimate ккал/сутки'),
                  ] else if (target == null)
                    TextButton(
                      onPressed: openProfile,
                      child: Text(
                        isMinor
                            ? 'Добавить данные для оценки'
                            : 'Заполнить профиль',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
