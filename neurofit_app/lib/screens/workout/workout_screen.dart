import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/workout_plan.dart';
import '../../providers/auth_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/workout_catalog_service.dart';
import '../../theme/neurofit_theme.dart';
import '../../training/training_store.dart';
import '../../widgets/bento_card.dart';
import 'exercise_detail_screen.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});
  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  bool _myWorkouts = true;
  bool _homeWorkout = false;
  WorkoutCategoryInfo? _category;

  Future<void> _launch(WorkoutPlan plan) async {
    if (plan.exercises.isEmpty) return;
    final workout = context.read<WorkoutProvider>();
    final userId =
        TrainingStore.accountIdFor(context.read<AuthProvider>().user?.id);
    try {
      await workout.startWorkout(userId: userId, plan: plan);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Workout could not be saved on this device.'),
        ));
      }
      return;
    }
    if (!mounted) return;
    final complete = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => ExerciseDetailScreen(
                exercise: plan.exercises.first,
                exercises: plan.exercises,
                exerciseIndex: 0,
                totalExercises: plan.exercises.length)));
    if (complete == true) {
      try {
        await workout.endWorkout();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                const Text('Workout could not be saved yet. You can retry.'),
          ));
        }
      }
    } else {
      try {
        await workout.abandonWorkout();
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content:
                  Text('Could not save the abandoned workout. Please retry.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().user;
    final days = WorkoutCatalogService.generate7DayPlanCustom(
        profile: profile, isHomeWorkout: _homeWorkout);
    final categories = WorkoutCatalogService.categories;
    return Scaffold(
      appBar: AppBar(title: Text(_category?.title ?? 'Workout catalog')),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (_category != null) ...[
                      TextButton.icon(
                          onPressed: () => setState(() => _category = null),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('All categories')),
                      const SizedBox(height: 8),
                      BentoCard(
                          glowColor: NeuroFitTokens.cyan,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _Label('TRAINING CATEGORY'),
                                const SizedBox(height: 8),
                                Text(_category!.title,
                                    style: const TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                Text(_category!.description,
                                    style: const TextStyle(
                                        color: NeuroFitTokens.textSecondary)),
                              ])),
                      const SizedBox(height: 12),
                      for (final plan in _category!.plans)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PlanCard(plan: plan, onStart: _launch)),
                    ] else ...[
                      const Text('Find your next session',
                          style: TextStyle(
                              fontSize: 27, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      const Text(
                          'Explore structured plans or your weekly schedule.',
                          style:
                              TextStyle(color: NeuroFitTokens.textSecondary)),
                      const SizedBox(height: 18),
                      SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                                value: true,
                                label: Text('My week'),
                                icon: Icon(Icons.calendar_today_outlined)),
                            ButtonSegment(
                                value: false,
                                label: Text('All plans'),
                                icon: Icon(Icons.grid_view_outlined)),
                          ],
                          selected: {
                            _myWorkouts
                          },
                          onSelectionChanged: (value) =>
                              setState(() => _myWorkouts = value.first)),
                      const SizedBox(height: 20),
                      if (_myWorkouts) ...[
                        BentoCard(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              const _Label('YOUR TRAINING PROFILE'),
                              const SizedBox(height: 8),
                              Text(
                                  '${profile?.fitnessGoal.replaceAll('_', ' ') ?? 'General fitness'} · '
                                  '${profile?.workoutDaysPerWeek ?? 3} target days / week',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ])),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                              child: _ModeButton(
                                  label: 'Gym',
                                  selected: !_homeWorkout,
                                  icon: Icons.fitness_center_outlined,
                                  onTap: () =>
                                      setState(() => _homeWorkout = false))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _ModeButton(
                                  label: 'Home',
                                  selected: _homeWorkout,
                                  icon: Icons.home_outlined,
                                  onTap: () =>
                                      setState(() => _homeWorkout = true))),
                        ]),
                        const SizedBox(height: 18),
                        const _Label('THIS WEEK'),
                        const SizedBox(height: 12),
                        for (final day in days)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: day.isRestDay
                                  ? BentoCard(
                                      child: Row(children: [
                                      const Icon(Icons.nightlight_outlined,
                                          color: NeuroFitTokens.cyan),
                                      const SizedBox(width: 12),
                                      Expanded(
                                          child: Text(
                                              '${day.dayName} · Recovery day',
                                              style: const TextStyle(
                                                  fontWeight:
                                                      FontWeight.w700))),
                                      Text(day.dateString,
                                          style: const TextStyle(
                                              color: NeuroFitTokens
                                                  .textSecondary)),
                                    ]))
                                  : _PlanCard(
                                      plan: day.plan!,
                                      day: day,
                                      onStart: _launch)),
                      ] else ...[
                        const _Label('TRAINING CATEGORIES'),
                        const SizedBox(height: 12),
                        LayoutBuilder(builder: (context, constraints) {
                          final tileWidth = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final category in categories)
                                SizedBox(
                                    width: tileWidth,
                                    child: BentoCard(
                                        onTap: () => setState(
                                            () => _category = category),
                                        child: SizedBox(
                                            height: 128,
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Icon(
                                                      Icons
                                                          .fitness_center_outlined,
                                                      color:
                                                          NeuroFitTokens.cyan),
                                                  const Spacer(),
                                                  Text(category.title,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700)),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                      '${category.plans.length} plans',
                                                      style: const TextStyle(
                                                          fontSize: 11,
                                                          color: NeuroFitTokens
                                                              .textSecondary)),
                                                ]))))
                            ],
                          );
                        }),
                      ],
                    ],
                  ]))),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton(
      {required this.label,
      required this.selected,
      required this.icon,
      required this.onTap});
  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => BentoCard(
      onTap: onTap,
      glowColor: selected ? NeuroFitTokens.cyan : null,
      child: Row(children: [
        Icon(icon,
            color:
                selected ? NeuroFitTokens.cyan : NeuroFitTokens.textSecondary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const Spacer(),
        if (selected)
          const Icon(Icons.check, color: NeuroFitTokens.cyan, size: 18),
      ]));
}

class _PlanCard extends StatefulWidget {
  const _PlanCard({required this.plan, required this.onStart, this.day});
  final WorkoutPlan plan;
  final DayWorkoutPlan? day;
  final ValueChanged<WorkoutPlan> onStart;
  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  int _selectedDay = 0;
  bool _details = false;
  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final programDay =
        plan.programDays.isEmpty ? null : plan.programDays[_selectedDay];
    final exercises = programDay?.exercises ?? plan.exercises;
    final summary = plan.summary;
    return BentoCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(
                widget.day == null
                    ? plan.name
                    : '${widget.day!.dayName} · ${plan.name}',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700))),
        if (widget.day != null)
          Text(widget.day!.dateString,
              style: const TextStyle(
                  color: NeuroFitTokens.textSecondary, fontSize: 11)),
      ]),
      const SizedBox(height: 6),
      Text(plan.description,
          maxLines: _details ? 5 : 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: NeuroFitTokens.textSecondary, fontSize: 12)),
      const SizedBox(height: 12),
      Wrap(spacing: 7, runSpacing: 7, children: [
        _Tag('${plan.durationMinutes} min'),
        _Tag('${exercises.length} exercises'),
        _Tag(plan.intensity),
        for (final tag in plan.tags.take(2)) _Tag(tag),
      ]),
      if (plan.programDays.isNotEmpty) ...[
        const SizedBox(height: 14),
        const _Label('PROGRAM DAY'),
        const SizedBox(height: 8),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (var i = 0; i < plan.programDays.length; i++)
                Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                        label: Text('Day ${i + 1}'),
                        selected: _selectedDay == i,
                        onSelected: (_) => setState(() => _selectedDay = i)))
            ])),
        const SizedBox(height: 8),
        Text(programDay!.dayTitle,
            style: const TextStyle(
                color: NeuroFitTokens.cyan, fontWeight: FontWeight.w700)),
      ],
      if (summary != null) ...[
        const SizedBox(height: 12),
        Text('${summary.trainingLevel} · ${summary.equipmentRequired}',
            style: const TextStyle(
                color: NeuroFitTokens.textSecondary, fontSize: 12)),
      ],
      TextButton.icon(
          onPressed: () => setState(() => _details = !_details),
          icon: Icon(_details ? Icons.expand_less : Icons.expand_more),
          label: Text(_details ? 'Hide exercises' : 'View exercises')),
      if (_details) ...[
        for (var i = 0; i < exercises.length; i++)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(
                    child: Text(exercises[i].name,
                        style: const TextStyle(fontSize: 13))),
                Text('${exercises[i].sets} × ${exercises[i].reps}',
                    style: const TextStyle(
                        color: NeuroFitTokens.textSecondary, fontSize: 12)),
              ])),
      ],
      const SizedBox(height: 6),
      SizedBox(
          width: double.infinity,
          child: FilledButton(
              onPressed: exercises.isEmpty
                  ? null
                  : () => widget.onStart(WorkoutPlan(
                      id: programDay == null
                          ? plan.id
                          : '${plan.id}_d$_selectedDay',
                      name: programDay == null
                          ? plan.name
                          : '${plan.name} (${programDay.dayTitle})',
                      description: programDay?.focusArea ?? plan.description,
                      intensity: plan.intensity,
                      durationMinutes: plan.durationMinutes,
                      exercises: exercises,
                      readinessThresholdMin: plan.readinessThresholdMin,
                      readinessThresholdMax: plan.readinessThresholdMax,
                      tags: plan.tags)),
              child: const Text('Start workout'))),
    ]));
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
          color: NeuroFitTokens.elevated,
          borderRadius: BorderRadius.circular(8)),
      child: Text(text,
          style: const TextStyle(
              fontSize: 10, color: NeuroFitTokens.textSecondary)));
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: NeuroFitTokens.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2));
}
