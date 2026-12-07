import 'package:flutter/material.dart';

import '../state/session.dart';
import 'dashboard_screen.dart';
import 'meal_screens.dart';
import 'profile_screen.dart';
import 'workout_screens.dart';

enum _Tab {
  dashboard('Главная', Icons.home_outlined, Icons.home),
  nutrition('Питание', Icons.restaurant_outlined, Icons.restaurant),
  workouts('Тренировки', Icons.fitness_center_outlined, Icons.fitness_center),
  profile('Профиль', Icons.person_outline, Icons.person);

  const _Tab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.session});

  final SessionController session;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _Tab _tab = _Tab.dashboard;

  void _open(_Tab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_tab == _Tab.dashboard ? 'FitTrack' : _tab.label),
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: switch (_tab) {
        _Tab.dashboard => DashboardScreen(
          session: widget.session,
          openMeals: () => _open(_Tab.nutrition),
          openWorkouts: () => _open(_Tab.workouts),
          openProfile: () => _open(_Tab.profile),
        ),
        _Tab.nutrition => MealsScreen(api: widget.session.api),
        _Tab.workouts => WorkoutsScreen(api: widget.session.api),
        _Tab.profile => ProfileScreen(session: widget.session),
      },
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab.index,
      onDestinationSelected: (index) => _open(_Tab.values[index]),
      destinations: [
        for (final tab in _Tab.values)
          NavigationDestination(
            icon: Icon(tab.icon),
            selectedIcon: Icon(tab.selectedIcon),
            label: tab.label,
          ),
      ],
    ),
  );
}
