import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/neurofit_theme.dart';
import '../../widgets/bento_card.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late String _goal;
  late int _days;
  bool _saving = false;
  static const _goals = [
    (
      'muscle_gain',
      'Muscle gain',
      'Build strength and size',
      Icons.fitness_center_outlined
    ),
    (
      'weight_loss',
      'Weight loss',
      'Train toward a leaner body',
      Icons.local_fire_department_outlined
    ),
    (
      'general_fitness',
      'General fitness',
      'Move better and feel stronger',
      Icons.bolt_outlined
    ),
    (
      'endurance',
      'Endurance',
      'Build stamina and aerobic capacity',
      Icons.directions_run_outlined
    ),
    (
      'flexibility',
      'Flexibility',
      'Improve mobility and range',
      Icons.self_improvement_outlined
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _goal = user?.fitnessGoal ?? 'general_fitness';
    _days = user?.workoutDaysPerWeek ?? 3;
  }

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || _saving) return;
    setState(() => _saving = true);
    await auth.updateProfile(
        user.copyWith(fitnessGoal: _goal, workoutDaysPerWeek: _days));
    if (!mounted) return;
    setState(() => _saving = false);
    if (auth.error == null) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error!)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Fitness goals')),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      const Text('PRIMARY GOAL', style: _label),
                      const SizedBox(height: 12),
                      for (final option in _goals)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: BentoCard(
                                onTap: () => setState(() => _goal = option.$1),
                                glowColor: _goal == option.$1
                                    ? NeuroFitTokens.cyan
                                    : null,
                                child: Row(children: [
                                  Icon(option.$4, color: NeuroFitTokens.cyan),
                                  const SizedBox(width: 14),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(option.$2,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 3),
                                        Text(option.$3,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: NeuroFitTokens
                                                    .textSecondary)),
                                      ])),
                                  if (_goal == option.$1)
                                    const Icon(Icons.check_circle_outline,
                                        color: NeuroFitTokens.cyan),
                                ]))),
                      const SizedBox(height: 12),
                      const Text('WORKOUT DAYS PER WEEK', style: _label),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (var day = 2; day <= 7; day++)
                          SizedBox(
                              width: 48,
                              height: 48,
                              child: OutlinedButton(
                                  onPressed: () => setState(() => _days = day),
                                  style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      backgroundColor: _days == day
                                          ? NeuroFitTokens.cyan
                                          : NeuroFitTokens.card,
                                      foregroundColor: _days == day
                                          ? NeuroFitTokens.canvas
                                          : NeuroFitTokens.textPrimary,
                                      side: BorderSide(
                                          color: _days == day
                                              ? NeuroFitTokens.cyan
                                              : NeuroFitTokens.borderTop),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14))),
                                  child: Text('$day')))
                      ]),
                      const SizedBox(height: 28),
                      FilledButton(
                          onPressed: _saving ? null : _save,
                          child:
                              Text(_saving ? 'Saving…' : 'Save fitness goals')),
                    ]))),
      );
  static const _label = TextStyle(
      color: NeuroFitTokens.textSecondary,
      fontSize: 11,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w700);
}
