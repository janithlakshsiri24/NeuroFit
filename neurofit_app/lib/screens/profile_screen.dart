import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../theme/neurofit_theme.dart';
import '../training/training_store.dart';
import '../widgets/design_system_components.dart';

/// Profile UI for the Phase 3 redesign. All activity counts come from the
/// signed-in account's canonical local TrainingStore entities.
class NeuroFitProfileScreen extends StatefulWidget {
  const NeuroFitProfileScreen({super.key, this.showNavigationBar = true});

  /// Set false when the shared navigation shell owns the bottom bar.
  final bool showNavigationBar;

  @override
  State<NeuroFitProfileScreen> createState() => _NeuroFitProfileScreenState();
}

class _NeuroFitProfileScreenState extends State<NeuroFitProfileScreen> {
  bool _loading = true;
  String? _error;

  static const _goalLabels = {
    'weight_loss': 'Weight loss',
    'muscle_gain': 'Muscle gain',
    'general_fitness': 'General fitness',
    'endurance': 'Endurance',
    'flexibility': 'Flexibility',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        final store = context.read<TrainingStore>();
        final accountId = TrainingStore.accountIdFor(user.id);
        await store.initialize(accountId);
        if (!store.ready || store.uid != accountId) {
          throw StateError('Local profile history is not ready.');
        }
      }
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Your local profile data could not be loaded.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final health = context.watch<HealthProvider>();
    final store = context.watch<TrainingStore>();
    final user = auth.user;

    return Theme(
      data: NeuroFitUiTheme.light,
      child: Scaffold(
        backgroundColor: NeuroFitUiTokens.bg,
        appBar: AppBar(
          backgroundColor: NeuroFitUiTokens.bg,
          title: const UiText('Profile', style: UiTextStyle.title2),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: NeuroFitUiSpace.s2),
              child: UiIconButton(
                icon: Icons.security_outlined,
                label: 'Account security',
                onPressed: () =>
                    Navigator.pushNamed(context, '/account-security'),
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _content(context, auth, health, store, user),
          ),
        ),
        bottomNavigationBar: widget.showNavigationBar
            ? UiFloatingTabBar(
                selected: 'Profile',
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
    AuthProvider auth,
    HealthProvider health,
    TrainingStore store,
    UserProfile? user,
  ) {
    if (_loading || auth.restoring) return _loadingState();
    if (_error != null) {
      return UiScreen(
        child: UiErrorState(
          title: 'Profile unavailable',
          help: _error!,
          onRetry: _load,
        ),
      );
    }
    if (user == null) {
      return UiScreen(
        child: UiEmptyState(
          title: 'No profile is signed in',
          help: 'Sign in to view your NeuroFit profile.',
          action: 'Sign in',
          onAction: () => Navigator.pushNamed(context, AppRoutes.login),
          icon: Icons.person_outline_rounded,
        ),
      );
    }
    if (!store.ready || store.uid != TrainingStore.accountIdFor(user.id)) {
      return _loadingState();
    }

    final sessions = store.rows('session');
    final completedSessions = sessions
        .where((session) =>
            session['finished'] == true && session['abandoned'] != true)
        .length;
    final readinessDays = store
        .readinessHistory()
        .where((score) => score.score != null)
        .map((score) => score.date.toUtc().toIso8601String().substring(0, 10))
        .toSet()
        .length;
    final formChecks =
        store.formHistory(limit: store.rows('form_event').length).length;
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final weeklyCompleted = sessions.where((session) {
      if (session['finished'] != true || session['abandoned'] == true) {
        return false;
      }
      final completedAt = DateTime.tryParse(
        '${session['finishedAt'] ?? session['date'] ?? ''}',
      );
      return completedAt != null && !completedAt.isBefore(weekStart);
    }).length;
    final weeklyTarget = user.workoutDaysPerWeek;
    final hasActivity = completedSessions + readinessDays + formChecks > 0;
    final healthConnected = health.hasHealthDataConsent && health.isConnected;

    return UiScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UiAvatar(
                      initials: _initials(user.displayName),
                      size: NeuroFitUiSpace.avatarProfile,
                    ),
                    const SizedBox(width: NeuroFitUiSpace.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiText(
                            user.displayName.isEmpty
                                ? 'NeuroFit user'
                                : user.displayName,
                            style: UiTextStyle.title1,
                            maxLines: 2,
                          ),
                          UiText(
                            user.email.isEmpty ? '—' : user.email,
                            style: UiTextStyle.caption,
                            color: NeuroFitUiTokens.inkMuted,
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: NeuroFitUiSpace.s4),
                Wrap(
                  spacing: NeuroFitUiSpace.s2,
                  runSpacing: NeuroFitUiSpace.s2,
                  children: [
                    UiBadge(
                      label: auth.isDemoMode
                          ? 'Local Offline Mode'
                          : 'Firebase Signed In',
                      icon: auth.isDemoMode
                          ? Icons.cloud_off_outlined
                          : Icons.verified_user_outlined,
                    ),
                    UiBadge(
                      label: healthConnected
                          ? 'Health Connect Connected'
                          : !health.isAvailableOnDevice
                              ? 'Health Connect Unavailable'
                              : !health.hasHealthDataConsent
                                  ? 'Health Setup Needed'
                                  : !health.isConnected
                                      ? 'Health Permission Needed'
                                      : health.hasPartialHealthPermissions
                                          ? 'Health Permissions Partial'
                                          : 'Health Connect Connected',
                      icon: healthConnected
                          ? Icons.favorite_outline_rounded
                          : Icons.heart_broken_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          if (auth.isDemoMode) ...[
            const UiText('Wearable demo data', style: UiTextStyle.title2),
            const SizedBox(height: NeuroFitUiSpace.s3),
            UiSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const UiText('Simulate Wearable Source',
                      style: UiTextStyle.bodyStrong),
                  const SizedBox(height: NeuroFitUiSpace.s1),
                  const UiText(
                    'Presets use sample measurements through the readiness formula. They are not live wearable or Health Connect data.',
                    style: UiTextStyle.caption,
                    color: NeuroFitUiTokens.inkMuted,
                  ),
                  const SizedBox(height: NeuroFitUiSpace.s2),
                  DropdownButton<WearableDemoPreset?>(
                    isExpanded: true,
                    value: health.demoPreset,
                    hint: const Text('Choose a demo source'),
                    items: [
                      const DropdownMenuItem<WearableDemoPreset?>(
                        value: null,
                        child: Text('No simulated source'),
                      ),
                      ...WearableDemoPreset.values.map(
                        (preset) => DropdownMenuItem<WearableDemoPreset?>(
                          value: preset,
                          child: Text(preset.label),
                        ),
                      ),
                    ],
                    onChanged: health.selectDemoPreset,
                  ),
                  if (health.isSimulatedReadiness) ...[
                    const SizedBox(height: NeuroFitUiSpace.s2),
                    const UiBadge(
                      label: 'Simulated Demo Data',
                      icon: Icons.science_outlined,
                    ),
                    if (health.readinessScore?.score case final score?)
                      Padding(
                        padding: const EdgeInsets.only(top: NeuroFitUiSpace.s2),
                        child: UiText('Demo readiness: $score',
                            style: UiTextStyle.bodyStrong),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: NeuroFitUiSpace.sectionGap),
          ],
          const UiText('Your training', style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiDarkStatsCard(
            stats: [
              (value: _count(completedSessions), label: 'Completed sessions'),
              (value: _count(readinessDays), label: 'Readiness days'),
              (value: _count(formChecks), label: 'Form checks'),
            ],
            progress: weeklyTarget > 0
                ? (weeklyCompleted / weeklyTarget).clamp(0.0, 1.0).toDouble()
                : 0,
            progressLabel: weeklyTarget > 0
                ? 'This week · $weeklyCompleted / $weeklyTarget sessions'
                : 'Weekly workout target not set',
            actionLabel: 'Activity',
            onAction: () => Navigator.pushNamed(context, AppRoutes.training),
          ),
          if (!hasActivity) ...[
            const SizedBox(height: NeuroFitUiSpace.s3),
            UiEmptyState(
              title: 'No training history yet',
              help: 'Completed workouts and form checks will show here.',
              action: 'View workouts',
              onAction: () => Navigator.pushNamed(context, AppRoutes.workout),
            ),
          ],
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          const UiText('Fitness goals', style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText(
                  _goalLabels[user.fitnessGoal] ?? 'Goal not set',
                  style: UiTextStyle.bodyStrong,
                ),
                const SizedBox(height: NeuroFitUiSpace.s1),
                UiText(
                  '${user.workoutDaysPerWeek} workout days per week',
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkMuted,
                ),
                const SizedBox(height: NeuroFitUiSpace.s3),
                UiPillButton(
                  label: 'Edit fitness goals',
                  variant: UiButtonVariant.ghost,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.goals),
                ),
              ],
            ),
          ),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          const UiText('Account & privacy', style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiListRow(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy & data',
            subtitle: 'Health-data consent, export, and delete controls',
            onTap: () => Navigator.pushNamed(context, '/privacy'),
          ),
          const SizedBox(height: NeuroFitUiSpace.s2),
          UiListRow(
            icon: Icons.security_outlined,
            title: 'Account security',
            subtitle: 'Sign-in and account protection',
            onTap: () => Navigator.pushNamed(context, '/account-security'),
          ),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          const UiText('Preview', style: UiTextStyle.title2),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiListRow(
            icon: Icons.palette_outlined,
            title: 'Design Gallery',
            subtitle: 'Preview the new UI components',
            onTap: () => Navigator.pushNamed(context, AppRoutes.designGallery),
          ),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          UiPillButton(
            label: 'Sign out',
            icon: Icons.logout_rounded,
            variant: UiButtonVariant.ghost,
            onPressed: () => _signOut(context),
          ),
        ],
      ),
    );
  }

  Widget _loadingState() => const UiScreen(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiSkeletonBlock(
                width: NeuroFitUiSpace.skeletonPreviewWidth,
                height: NeuroFitUiSpace.title1Size),
            SizedBox(height: NeuroFitUiSpace.s3),
            UiSkeletonBlock(height: NeuroFitUiSpace.avatarProfile),
            SizedBox(height: NeuroFitUiSpace.sectionGap),
            UiSkeletonBlock(height: NeuroFitUiSpace.previewHeight),
            SizedBox(height: NeuroFitUiSpace.sectionGap),
            UiSkeletonBlock(height: NeuroFitUiSpace.buttonHeight),
          ],
        ),
      );

  String _count(int count) => count == 0 ? '—' : '$count';

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'N';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  void _navigateTab(BuildContext context, String tab) {
    final route = switch (tab) {
      'Home' => AppRoutes.home,
      'Workouts' => AppRoutes.workout,
      'Activity' => AppRoutes.home,
      _ => AppRoutes.profile,
    };
    if (route == AppRoutes.home && tab == 'Activity') {
      Navigator.pushNamed(context, route, arguments: 2);
    } else if (route != AppRoutes.profile) {
      Navigator.pushNamed(context, route);
    }
  }
}
