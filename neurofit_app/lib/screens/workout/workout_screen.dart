import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../models/exercise.dart';
import '../../models/user_profile.dart';
import '../../models/workout_plan.dart';
import '../../providers/auth_provider.dart';
import '../../providers/workout_provider.dart';
import '../../services/workout_catalog_service.dart';
import '../../theme/neurofit_theme.dart';
import '../../training/training_screen.dart';
import '../../training/training_store.dart';
import '../../widgets/design_system_components.dart';
import 'exercise_detail_screen.dart';
import 'guidance_video_screen.dart';

/// Workout discovery backed by the built-in plan catalog and the user's local
/// routines and sessions. It deliberately does not use the small backend demo
/// exercise list as the catalog.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, this.showNavigationBar = true});

  /// Set false when the shared navigation shell owns the bottom bar.
  final bool showNavigationBar;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  String _filter = 'All plans';
  bool _homeWorkout = false;
  bool _loading = true;
  String? _error;

  List<WorkoutCategoryInfo> get _categories => WorkoutCatalogService.categories;

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = context.read<AuthProvider>().user;
      final store = context.read<TrainingStore>();
      await store.initialize(TrainingStore.accountIdFor(profile?.id));
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Your workout library could not be loaded. Try again.';
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().user;
    final store = context.watch<TrainingStore>();
    final workout = context.watch<WorkoutProvider>();
    final filterLabels = [
      'All plans',
      ..._categories.map((category) => category.title),
      'My routines',
      'History',
    ];

    return Theme(
      data: NeuroFitUiTheme.light,
      child: Scaffold(
        backgroundColor: NeuroFitUiTokens.bg,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _loading
                ? _loadingView()
                : _error != null
                    ? _errorView()
                    : !store.ready
                        ? _loadingView()
                        : _content(
                            context, profile, store, workout, filterLabels),
          ),
        ),
        bottomNavigationBar: widget.showNavigationBar
            ? UiFloatingTabBar(
                selected: 'Workouts',
                onSelect: (tab) => _navigateTab(context, tab),
                onVisionCoach: () =>
                    Navigator.pushNamed(context, AppRoutes.visionCoach),
              )
            : null,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    UserProfile? profile,
    TrainingStore store,
    WorkoutProvider workout,
    List<String> filterLabels,
  ) {
    final routines = [...store.rows('routine')]..sort((a, b) =>
        (a['weekday'] as num? ?? 0).compareTo(b['weekday'] as num? ?? 0));
    final sessions = [...store.rows('session')]
      ..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    final week = WorkoutCatalogService.generate7DayPlanCustom(
      profile: profile,
      isHomeWorkout: _homeWorkout,
    );

    return UiScreen(
      bottomInset: widget.showNavigationBar
          ? NeuroFitUiSpace.navContentInset
          : NeuroFitUiSpace.s4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const UiText('Your training', style: UiTextStyle.display),
                    UiText(
                      '${store.exercises.length} exercises · ${routines.length} saved routines',
                      style: UiTextStyle.caption,
                      color: NeuroFitUiTokens.inkMuted,
                    ),
                  ],
                ),
              ),
              UiIconButton(
                icon: Icons.add_rounded,
                label: 'Create a routine',
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.training),
              ),
            ],
          ),
          const SizedBox(height: NeuroFitUiSpace.s5),
          if (workout.todaysWorkout case final plan?) ...[
            UiHeroCtaCard(
              title: 'Today’s adaptive session',
              caption: '${plan.name} · ${plan.durationMinutes} min',
              onTap: () => _startPlan(context, workout, plan),
            ),
            const SizedBox(height: NeuroFitUiSpace.s5),
          ],
          Row(
            children: [
              const Expanded(
                child: UiText('Find a workout', style: UiTextStyle.title2),
              ),
              if (_filter == 'All plans')
                TextButton.icon(
                  onPressed: () => setState(() => _homeWorkout = !_homeWorkout),
                  icon: Icon(_homeWorkout
                      ? Icons.home_outlined
                      : Icons.fitness_center_outlined),
                  label: Text(_homeWorkout ? 'Home' : 'Gym'),
                ),
            ],
          ),
          const SizedBox(height: NeuroFitUiSpace.s2),
          Wrap(
            spacing: NeuroFitUiSpace.s2,
            runSpacing: NeuroFitUiSpace.s2,
            children: [
              for (final label in filterLabels)
                UiChip(
                  label: label,
                  selected: _filter == label,
                  onTap: () => setState(() => _filter = label),
                ),
            ],
          ),
          const SizedBox(height: NeuroFitUiSpace.s5),
          if (_filter == 'All plans') ...[
            _buildWeek(context, profile, week, workout),
            const SizedBox(height: NeuroFitUiSpace.s5),
            const UiText('Browse plans', style: UiTextStyle.title2),
            const SizedBox(height: NeuroFitUiSpace.s3),
            for (final category in _categories)
              Padding(
                padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.s3),
                child: _CategoryCard(
                  category: category,
                  onTap: () => setState(() => _filter = category.title),
                ),
              ),
          ] else if (_filter == 'My routines') ...[
            if (routines.isEmpty)
              UiEmptyState(
                title: 'No saved routines yet',
                help: 'Create a routine in Training to see it here.',
                action: 'Open routine builder',
                onAction: () =>
                    Navigator.pushNamed(context, AppRoutes.training),
                icon: Icons.playlist_add_outlined,
              )
            else
              for (final routine in routines)
                Padding(
                  padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.s3),
                  child: _RoutineCard(
                    routine: routine,
                    exercises: store.items(routine),
                    onStart: () => _startRoutine(context, routine),
                  ),
                ),
          ] else if (_filter == 'History') ...[
            if (sessions.isEmpty)
              UiEmptyState(
                title: 'No workout history yet',
                help: 'Completed or abandoned sessions will appear here.',
                action: 'Browse plans',
                onAction: () => setState(() => _filter = 'All plans'),
                icon: Icons.history_rounded,
              )
            else
              for (final session in sessions.take(30))
                Padding(
                  padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.s3),
                  child: _SessionCard(
                    session: session,
                    setCount: store.sets(session).length,
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SessionScreen(
                          routineId: '${session['routineId'] ?? ''}',
                          sessionId: '${session['id']}',
                        ),
                      ),
                    ),
                  ),
                ),
          ] else ...[
            _buildCategoryPlans(context, workout, _filter),
          ],
        ],
      ),
    );
  }

  Widget _buildWeek(
    BuildContext context,
    UserProfile? profile,
    List<DayWorkoutPlan> week,
    WorkoutProvider workout,
  ) {
    final today = DateTime.now().weekday;
    final day = week.firstWhere((item) =>
        const [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday'
            ].indexOf(item.dayName) +
            1 ==
        today);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const UiText('This week', style: UiTextStyle.title2),
      const SizedBox(height: NeuroFitUiSpace.s3),
      UiSurfaceCard(
        child: Row(children: [
          const Icon(Icons.calendar_month_outlined,
              color: NeuroFitUiTokens.accentText),
          const SizedBox(width: NeuroFitUiSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText(
                    day.isRestDay
                        ? 'Today · Recovery'
                        : 'Today · ${day.focusArea}',
                    style: UiTextStyle.bodyStrong),
                UiText(
                  day.isRestDay
                      ? 'Your weekly plan schedules a recovery day.'
                      : '${day.plan!.name} · ${day.plan!.durationMinutes} min',
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkMuted,
                  maxLines: 2,
                ),
              ],
            ),
          ),
          if (!day.isRestDay)
            IconButton(
              tooltip: 'Start today’s workout',
              onPressed: () => _startPlan(context, workout, day.plan!),
              icon: const Icon(Icons.play_circle_fill_rounded,
                  color: NeuroFitUiTokens.accent, size: 34),
            ),
        ]),
      ),
    ]);
  }

  Widget _buildCategoryPlans(
      BuildContext context, WorkoutProvider workout, String categoryTitle) {
    final category = _categories.firstWhere(
      (item) => item.title == categoryTitle,
      orElse: () => _categories.first,
    );
    if (category.plans.isEmpty) {
      return UiEmptyState(
        title: 'No plans in this category',
        help: 'Choose another training category.',
        action: 'All plans',
        onAction: () => setState(() => _filter = 'All plans'),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      UiText(category.description,
          style: UiTextStyle.caption, color: NeuroFitUiTokens.inkMuted),
      const SizedBox(height: NeuroFitUiSpace.s3),
      for (final plan in category.plans)
        Padding(
          padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.s3),
          child: _PlanCard(
            plan: plan,
            onStart: () => _startPlan(context, workout, plan),
            onExercise: (exercise) => _showExercise(context, workout, exercise),
          ),
        ),
    ]);
  }

  Widget _loadingView() => const UiScreen(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UiSkeletonBlock(
              width: NeuroFitUiSpace.workoutSkeletonTitleWidth,
              height: NeuroFitUiSpace.buttonCompactHeight),
          SizedBox(height: NeuroFitUiSpace.s4),
          UiSkeletonBlock(height: NeuroFitUiSpace.activitySkeletonRowHeight),
          SizedBox(height: NeuroFitUiSpace.s4),
          Row(children: [
            Expanded(
                child: UiSkeletonBlock(
                    height: NeuroFitUiSpace.buttonCompactHeight)),
            SizedBox(width: NeuroFitUiSpace.s2),
            Expanded(
                child: UiSkeletonBlock(
                    height: NeuroFitUiSpace.buttonCompactHeight)),
          ]),
          SizedBox(height: NeuroFitUiSpace.s4),
          UiSkeletonBlock(height: NeuroFitUiSpace.workoutSkeletonCardHeight),
          SizedBox(height: NeuroFitUiSpace.s3),
          UiSkeletonBlock(height: NeuroFitUiSpace.workoutSkeletonCardHeight),
        ]),
      );

  Widget _errorView() => UiScreen(
        child: UiErrorState(
          title: 'Workouts unavailable',
          help: _error ?? 'Your workout data could not be loaded.',
          onRetry: _load,
        ),
      );

  Future<void> _startPlan(
      BuildContext context, WorkoutProvider workout, WorkoutPlan plan) async {
    if (plan.exercises.isEmpty) return;
    final userId =
        TrainingStore.accountIdFor(context.read<AuthProvider>().user?.id);
    try {
      await workout.startWorkout(userId: userId, plan: plan);
      if (!context.mounted) return;
      final complete = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => ExerciseDetailScreen(
            exercise: plan.exercises.first,
            exercises: plan.exercises,
            exerciseIndex: 0,
            totalExercises: plan.exercises.length,
          ),
        ),
      );
      if (complete == true) {
        await workout.endWorkout();
      } else {
        await workout.abandonWorkout();
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Workout could not be saved. Please retry.')),
      );
    }
  }

  Future<void> _startRoutine(BuildContext context, Record routine) async {
    final items = context.read<TrainingStore>().items(routine);
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Add an exercise before starting this routine.')),
      );
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SessionScreen(routineId: '${routine['id']}'),
      ),
    );
  }

  void _showExercise(
      BuildContext context, WorkoutProvider workout, Exercise exercise) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Theme(
        data: NeuroFitUiTheme.light,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              NeuroFitUiSpace.screenPadding,
              NeuroFitUiSpace.s2,
              NeuroFitUiSpace.screenPadding,
              NeuroFitUiSpace.screenPadding,
            ),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText(exercise.name, style: UiTextStyle.title2),
                  const SizedBox(height: NeuroFitUiSpace.s2),
                  UiText(exercise.description,
                      style: UiTextStyle.body,
                      color: NeuroFitUiTokens.inkMuted),
                  const SizedBox(height: NeuroFitUiSpace.s3),
                  UiText(
                      '${exercise.sets} sets · ${exercise.reps} reps · ${exercise.muscleGroup}',
                      style: UiTextStyle.caption,
                      color: NeuroFitUiTokens.inkMuted),
                  if (exercise.formTips.isNotEmpty) ...[
                    const SizedBox(height: NeuroFitUiSpace.s3),
                    for (final tip in exercise.formTips.take(3))
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: NeuroFitUiSpace.s1),
                        child: UiText('• $tip', style: UiTextStyle.caption),
                      ),
                  ],
                  const SizedBox(height: NeuroFitUiSpace.s3),
                  Wrap(
                      spacing: NeuroFitUiSpace.s2,
                      runSpacing: NeuroFitUiSpace.s2,
                      children: [
                        UiPillButton(
                          label: 'Exercise guide',
                          icon: Icons.play_circle_outline_rounded,
                          variant: UiButtonVariant.dark,
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GuidanceVideoScreen(
                                    exerciseName: exercise.name,
                                    fallbackExercise: exercise,
                                  ),
                                ));
                          },
                        ),
                        UiPillButton(
                          label: 'Start exercise',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _startPlan(
                                context,
                                workout,
                                WorkoutPlan(
                                  id: 'exercise_${exercise.id}',
                                  name: exercise.name,
                                  description: exercise.description,
                                  intensity: exercise.difficulty,
                                  durationMinutes: (exercise.durationSeconds *
                                          exercise.sets ~/
                                          60)
                                      .clamp(1, 180),
                                  exercises: [exercise],
                                  readinessThresholdMin: 0,
                                  readinessThresholdMax: 100,
                                  tags: [exercise.muscleGroup],
                                ));
                          },
                        ),
                      ]),
                ]),
          ),
        ),
      ),
    );
  }

  void _navigateTab(BuildContext context, String tab) {
    switch (tab) {
      case 'Workouts':
        return;
      case 'Home':
        Navigator.pushNamed(context, AppRoutes.home, arguments: 0);
        break;
      case 'Activity':
        Navigator.pushNamed(context, AppRoutes.home, arguments: 2);
        break;
      case 'Profile':
        Navigator.pushNamed(context, AppRoutes.profile);
        break;
    }
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});
  final WorkoutCategoryInfo category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: NeuroFitUiSpace.touchTarget,
            height: NeuroFitUiSpace.touchTarget,
            decoration: BoxDecoration(
              color: NeuroFitUiTokens.accentTint,
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
            ),
            child: const Icon(Icons.fitness_center_rounded,
                color: NeuroFitUiTokens.accentText),
          ),
          const SizedBox(width: NeuroFitUiSpace.s3),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              UiText(category.title, style: UiTextStyle.bodyStrong),
              UiText('${category.plans.length} plans · ${category.badgeText}',
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkMuted,
                  maxLines: 2),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: NeuroFitUiTokens.inkMuted),
        ]),
      );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(
      {required this.plan, required this.onStart, required this.onExercise});
  final WorkoutPlan plan;
  final VoidCallback onStart;
  final ValueChanged<Exercise> onExercise;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UiText(plan.name, style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s2),
          UiText(plan.description,
              style: UiTextStyle.caption,
              color: NeuroFitUiTokens.inkMuted,
              maxLines: 3),
          const SizedBox(height: NeuroFitUiSpace.s3),
          Wrap(
              spacing: NeuroFitUiSpace.s2,
              runSpacing: NeuroFitUiSpace.s2,
              children: [
                UiBadge(
                    label: '${plan.durationMinutes} min',
                    icon: Icons.schedule_rounded),
                UiBadge(
                    label: '${plan.exercises.length} exercises',
                    icon: Icons.list_alt_rounded),
                UiBadge(label: plan.intensity, icon: Icons.bolt_rounded),
              ]),
          const SizedBox(height: NeuroFitUiSpace.s3),
          for (final exercise in plan.exercises.take(4))
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: UiText(exercise.name, style: UiTextStyle.bodyStrong),
              subtitle: UiText(
                  '${exercise.sets} × ${exercise.reps} · ${exercise.muscleGroup}',
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkMuted),
              trailing: const Icon(Icons.info_outline_rounded, size: 20),
              onTap: () => onExercise(exercise),
            ),
          if (plan.exercises.length > 4)
            UiText('+ ${plan.exercises.length - 4} more exercises',
                style: UiTextStyle.caption, color: NeuroFitUiTokens.inkMuted),
          const SizedBox(height: NeuroFitUiSpace.s3),
          SizedBox(
            width: double.infinity,
            child: UiPillButton(
              label: 'Start workout',
              icon: Icons.play_arrow_rounded,
              onPressed: plan.exercises.isEmpty ? null : onStart,
            ),
          ),
        ]),
      );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard(
      {required this.routine, required this.exercises, required this.onStart});
  final Record routine;
  final List<Record> exercises;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => UiSurfaceCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: UiText('${routine['name'] ?? 'Workout routine'}',
                    style: UiTextStyle.title2)),
            UiBadge(
                label: '${exercises.length} exercises',
                icon: Icons.list_alt_rounded),
          ]),
          const SizedBox(height: NeuroFitUiSpace.s2),
          UiText('Weekly schedule · ${routine['weekday'] ?? 'Unscheduled'}',
              style: UiTextStyle.caption, color: NeuroFitUiTokens.inkMuted),
          if (routine['recalibrationReason'] != null) ...[
            const SizedBox(height: NeuroFitUiSpace.s2),
            UiText('${routine['recalibrationReason']}',
                style: UiTextStyle.caption, color: NeuroFitUiTokens.accentText),
          ],
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiPillButton(
            label: 'Start routine',
            icon: Icons.play_arrow_rounded,
            onPressed: exercises.isEmpty ? null : onStart,
          ),
        ]),
      );
}

class _SessionCard extends StatelessWidget {
  const _SessionCard(
      {required this.session, required this.setCount, required this.onTap});
  final Record session;
  final int setCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = session['abandoned'] == true
        ? 'Abandoned'
        : session['finished'] == true
            ? 'Completed'
            : 'In progress';
    return UiSurfaceCard(
      onTap: onTap,
      child: Row(children: [
        const Icon(Icons.history_rounded, color: NeuroFitUiTokens.accentText),
        const SizedBox(width: NeuroFitUiSpace.s3),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          UiText('${session['name'] ?? 'Workout session'}',
              style: UiTextStyle.bodyStrong),
          UiText(
              '$status · $setCount logged sets · ${_formatDate(session['date'])}',
              style: UiTextStyle.caption,
              color: NeuroFitUiTokens.inkMuted),
        ])),
        const Icon(Icons.chevron_right_rounded),
      ]),
    );
  }

  String _formatDate(Object? value) {
    final date = DateTime.tryParse('$value');
    if (date == null) return 'Date unavailable';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
