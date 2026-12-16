import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../providers/vision_coach_provider.dart';
import '../widgets/design_system_components.dart';
import 'progress_screen.dart';
import 'readiness_hub_screen.dart';
import 'vision_coach_hud.dart';
import 'workout_logger_screen.dart';

class NeuroFitShell extends StatefulWidget {
  const NeuroFitShell({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<NeuroFitShell> createState() => _NeuroFitShellState();
}

class _NeuroFitShellState extends State<NeuroFitShell> {
  late int _selected = widget.initialTab;
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    _visited.add(widget.initialTab);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      ReadinessHubScreen(
        onStartWorkout: () => _select(2),
        showNavigationBar: false,
      ),
      _visited.contains(1)
          ? const VisionCoachHud(bottomOverlayPadding: 100)
          : const SizedBox.shrink(),
      _visited.contains(2)
          ? const WorkoutLoggerScreen()
          : const SizedBox.shrink(),
      _visited.contains(3) ? const ProgressScreen() : const SizedBox.shrink(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selected, children: screens),
      bottomNavigationBar: UiFloatingTabBar(
        selected: switch (_selected) {
          2 => 'Workouts',
          3 => 'Activity',
          _ => 'Home',
        },
        onSelect: _selectNavigationTab,
        onVisionCoach: () =>
            Navigator.pushNamed(context, AppRoutes.visionCoach),
      ),
    );
  }

  void _selectNavigationTab(String tab) {
    switch (tab) {
      case 'Home':
        _select(0);
        break;
      case 'Workouts':
        Navigator.pushNamed(context, AppRoutes.workout);
        break;
      case 'Activity':
        _select(3);
        break;
      case 'Profile':
        Navigator.pushNamed(context, AppRoutes.profile);
        break;
    }
  }

  void _select(int index) => setState(() {
        if (_selected == 1 && index != 1) {
          final coach = context.read<VisionCoachProvider>();
          if (coach.isAnalyzing) coach.stopAnalysis();
        }
        _visited.add(index);
        _selected = index;
      });
}
