import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/vision_coach_provider.dart';
import '../theme/neurofit_theme.dart';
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
      ReadinessHubScreen(onStartWorkout: () => _select(2)),
      _visited.contains(1)
          ? const VisionCoachHud(bottomOverlayPadding: 100)
          : const SizedBox.shrink(),
      _visited.contains(2)
          ? const WorkoutLoggerScreen()
          : const SizedBox.shrink(),
      _visited.contains(3) ? const ProgressScreen() : const SizedBox.shrink(),
    ];
    return Scaffold(
        body: Stack(children: [
      IndexedStack(index: _selected, children: screens),
      Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
              top: false,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      decoration: BoxDecoration(
                        color: NeuroFitTokens.elevated.withValues(alpha: .88),
                        border: Border.all(color: NeuroFitTokens.borderTop),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Row(children: [
                        _NavItem(
                            icon: Icons.dashboard_outlined,
                            label: 'Today',
                            index: 0,
                            selected: _selected,
                            onTap: _select),
                        _NavItem(
                            icon: Icons.center_focus_strong_outlined,
                            label: 'Coach',
                            index: 1,
                            selected: _selected,
                            onTap: _select),
                        _NavItem(
                            icon: Icons.fitness_center_outlined,
                            label: 'Workout',
                            index: 2,
                            selected: _selected,
                            onTap: _select),
                        _NavItem(
                            icon: Icons.show_chart_outlined,
                            label: 'Progress',
                            index: 3,
                            selected: _selected,
                            onTap: _select),
                      ]),
                    )),
              ))),
    ]));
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

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.icon,
      required this.label,
      required this.index,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String label;
  final int index, selected;
  final void Function(int) onTap;
  @override
  Widget build(BuildContext context) {
    final active = selected == index;
    return Expanded(
        child: InkWell(
            onTap: () => onTap(index),
            child: SizedBox(
                height: 68,
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon,
                          size: 21,
                          color: active
                              ? NeuroFitTokens.cyan
                              : NeuroFitTokens.textSecondary),
                      const SizedBox(height: 4),
                      Text(label,
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? NeuroFitTokens.textPrimary
                                  : NeuroFitTokens.textSecondary)),
                    ]))));
  }
}
