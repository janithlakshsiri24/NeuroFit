import 'package:flutter/material.dart';

import '../config/routes.dart';
import '../widgets/design_system_components.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';
import 'readiness_hub_screen.dart';
import 'workout/workout_screen.dart';
import 'workout_logger_screen.dart';

/// Persistent shell for the four main destinations. The center navigation
/// action opens the full-screen Vision Coach route without adding a second bar.
class NeuroFitShell extends StatefulWidget {
  const NeuroFitShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<NeuroFitShell> createState() => _NeuroFitShellState();
}

class _NeuroFitShellState extends State<NeuroFitShell> {
  late int _selected = widget.initialTab.clamp(0, 3).toInt();
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    _visited.add(_selected);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ReadinessHubScreen(
        onStartWorkout: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const WorkoutLoggerScreen()),
        ),
        showNavigationBar: false,
      ),
      _visited.contains(1)
          ? const WorkoutScreen(showNavigationBar: false)
          : const SizedBox.shrink(),
      _visited.contains(2) ? const ProgressScreen() : const SizedBox.shrink(),
      _visited.contains(3)
          ? const NeuroFitProfileScreen(showNavigationBar: false)
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selected, children: screens),
      bottomNavigationBar: UiFloatingTabBar(
        selected: const ['Home', 'Workouts', 'Activity', 'Profile'][_selected],
        onSelect: _selectDestination,
        onVisionCoach: () =>
            Navigator.pushNamed(context, AppRoutes.visionCoach),
      ),
    );
  }

  void _selectDestination(String tab) {
    final index = switch (tab) {
      'Home' => 0,
      'Workouts' => 1,
      'Activity' => 2,
      'Profile' => 3,
      _ => _selected,
    };
    if (index == _selected) return;
    setState(() {
      _visited.add(index);
      _selected = index;
    });
  }
}
