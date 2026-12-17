import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/readiness_score.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../providers/workout_provider.dart';
import '../services/privacy_service.dart';
import '../theme/neurofit_theme.dart';
import '../training/training_store.dart';
import '../widgets/design_system_components.dart';

/// Home dashboard built from the current profile, today's measured readiness,
/// the adaptive workout recommendation, and canonical local training records.
class ReadinessHubScreen extends StatefulWidget {
  const ReadinessHubScreen({
    super.key,
    this.onStartWorkout,
    this.showNavigationBar = true,
  });

  final VoidCallback? onStartWorkout;
  final bool showNavigationBar;

  @override
  State<ReadinessHubScreen> createState() => _ReadinessHubScreenState();
}

class _ReadinessHubScreenState extends State<ReadinessHubScreen> {
  bool _loading = true;
  String? _error;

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
      final auth = context.read<AuthProvider>();
      final profile = auth.user;
      final accountId = TrainingStore.accountIdFor(profile?.id);
      final store = context.read<TrainingStore>();
      final health = context.read<HealthProvider>();
      final workoutProvider = context.read<WorkoutProvider>();
      await store.initialize(accountId);
      if (!mounted) return;

      if (profile != null && !auth.isDemoMode) {
        await PrivacyService().loadHealthConsent(profile.id);
        if (!mounted) return;
      }
      await health.initialize(userId: profile?.id);
      if (!mounted) return;
      await health.fetchBiometricHistory(
        startDate: DateTime.now().subtract(const Duration(days: 7)),
        endDate: DateTime.now(),
      );
      if (!mounted) return;

      final score = _todayScore(
        health.readinessScore,
        store.readinessHistory(),
        DateTime.now().toUtc(),
      );
      if (score?.score != null) {
        await workoutProvider.fetchDailyWorkout(score!);
      }
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Home data could not be loaded. Your local records are safe.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final health = context.watch<HealthProvider>();
    final workout = context.watch<WorkoutProvider>();
    final store = context.watch<TrainingStore>();
    final profile = auth.user;

    return Theme(
      data: NeuroFitUiTheme.light,
      child: Scaffold(
        backgroundColor: NeuroFitUiTokens.bg,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _buildBody(context, auth, health, workout, store, profile),
          ),
        ),
        bottomNavigationBar: widget.showNavigationBar
            ? UiFloatingTabBar(
                selected: 'Home',
                onSelect: (tab) => _navigateTab(context, tab),
                onVisionCoach: () =>
                    Navigator.pushNamed(context, AppRoutes.visionCoach),
              )
            : null,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AuthProvider auth,
    HealthProvider health,
    WorkoutProvider workout,
    TrainingStore store,
    UserProfile? profile,
  ) {
    if (_loading || auth.restoring || health.isLoading || workout.isLoading) {
      return _loadingState();
    }
    if (_error != null) {
      return UiScreen(
        bottomInset: _screenBottomInset,
        child: UiErrorState(
          title: 'Today is unavailable',
          help: _error!,
          onRetry: _load,
        ),
      );
    }
    if (profile == null) {
      return UiScreen(
        bottomInset: _screenBottomInset,
        child: UiEmptyState(
          title: 'Your profile is not ready',
          help: 'Sign in or finish your profile to personalize Home.',
          action: 'View profile',
          onAction: () => Navigator.pushNamed(context, AppRoutes.profile),
          icon: Icons.person_outline_rounded,
        ),
      );
    }
    if (!store.ready || store.uid != TrainingStore.accountIdFor(profile.id)) {
      return _loadingState();
    }

    final score = _todayScore(
      health.readinessScore,
      store.readinessHistory(),
      DateTime.now().toUtc(),
    );
    final plan = score?.score == null ? null : workout.todaysWorkout;
    final sessions = store.rows('session');
    final completedSessions = sessions
        .where((session) =>
            session['finished'] == true && session['abandoned'] != true)
        .length;
    final readinessDays = store
        .readinessHistory()
        .where((entry) => entry.score != null)
        .map((entry) => _dayKey(entry.date.toUtc()))
        .toSet()
        .length;
    final hasHistory = completedSessions + readinessDays > 0;
    final localMode = auth.isDemoMode ||
        (plan?.tags.contains('Offline') ?? false) ||
        store.pending > 0 ||
        store.syncMessage != null;

    return UiScreen(
      bottomInset: _screenBottomInset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText(_greeting(), style: UiTextStyle.display),
                    UiText(
                      _firstName(profile.displayName),
                      style: UiTextStyle.title1,
                    ),
                  ],
                ),
              ),
              UiAvatar(
                initials: _initials(profile.displayName),
                size: NeuroFitUiSpace.avatarHome,
              ),
            ],
          ),
          const SizedBox(height: NeuroFitUiSpace.s3),
          Wrap(
            spacing: NeuroFitUiSpace.s2,
            runSpacing: NeuroFitUiSpace.s2,
            children: [
              UiBadge(
                label: localMode ? 'Local Mode' : 'Firebase Signed In',
                icon: localMode
                    ? Icons.cloud_off_outlined
                    : Icons.cloud_done_outlined,
              ),
              UiBadge(
                label: !health.isAvailableOnDevice
                    ? 'Health Connect Unavailable'
                    : !health.hasHealthDataConsent
                        ? 'Health Setup Needed'
                        : !health.isConnected
                            ? 'Health Permission Needed'
                            : health.hasPartialHealthPermissions
                                ? 'Health Permissions Partial'
                                : score?.score == null
                                    ? 'Health Connect Connected'
                                    : 'Health Connect Synced',
                icon: !health.isConnected
                    ? Icons.heart_broken_outlined
                    : Icons.favorite_outline_rounded,
              ),
            ],
          ),
          if (health.readinessSourceLabel case final sourceLabel?) ...[
            const SizedBox(height: NeuroFitUiSpace.s2),
            UiBadge(
              label: sourceLabel,
              icon: health.isSimulatedReadiness
                  ? Icons.science_outlined
                  : Icons.sync_rounded,
            ),
          ],
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          UiSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiText("Today's suggestion", style: UiTextStyle.caption),
                const SizedBox(height: NeuroFitUiSpace.s2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: UiText(
                        score?.score == null ? '—' : '${score!.score}',
                        style: UiTextStyle.stat,
                      ),
                    ),
                    UiText(
                      score?.score == null
                          ? 'Readiness unavailable'
                          : score!.category,
                      style: UiTextStyle.caption,
                      color: NeuroFitUiTokens.inkMuted,
                    ),
                  ],
                ),
                const SizedBox(height: NeuroFitUiSpace.s2),
                UiText(
                  plan?.name ?? 'No adaptive session available yet',
                  style: UiTextStyle.bodyStrong,
                ),
                const SizedBox(height: NeuroFitUiSpace.s1),
                UiText(
                  plan?.description ??
                      (score?.score == null
                          ? 'A recommendation appears when today’s measured readiness is available. ${health.connectionStatus}'
                          : score!.recommendation),
                  style: UiTextStyle.caption,
                  color: NeuroFitUiTokens.inkMuted,
                ),
                if (plan != null) ...[
                  const SizedBox(height: NeuroFitUiSpace.s2),
                  UiText(
                    '${plan.intensity} · ${plan.durationMinutes} minutes',
                    style: UiTextStyle.label,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: NeuroFitUiSpace.s3),
          UiHeroCtaCard(
            title: plan == null ? 'Open Vision Coach' : "Start today's session",
            caption: plan == null
                ? 'Explore guided form coaching while readiness is unavailable.'
                : plan.name,
            onTap: plan == null
                ? () => Navigator.pushNamed(context, AppRoutes.visionCoach)
                : (widget.onStartWorkout ??
                    () => Navigator.pushNamed(context, AppRoutes.training)),
          ),
          const SizedBox(height: NeuroFitUiSpace.sectionGap),
          Row(
            children: [
              Expanded(
                child: UiStatTile(
                  label: 'Completed sessions',
                  value: _count(completedSessions),
                  icon: Icons.fitness_center_outlined,
                ),
              ),
              const SizedBox(width: NeuroFitUiSpace.s3),
              Expanded(
                child: UiStatTile(
                  label: 'Readiness days',
                  value: _count(readinessDays),
                  icon: Icons.monitor_heart_outlined,
                  dark: true,
                ),
              ),
            ],
          ),
          if (!hasHistory) ...[
            const SizedBox(height: NeuroFitUiSpace.s3),
            UiEmptyState(
              title: 'No training history yet',
              help:
                  'Completed sessions and measured readiness will appear here.',
              action: 'View profile',
              onAction: () => Navigator.pushNamed(context, AppRoutes.profile),
            ),
          ],
          const SizedBox(height: NeuroFitUiSpace.s3),
          const UiSurfaceCard(
            child: UiText(
              'NeuroFit provides general wellness guidance, not medical advice or a diagnosis. Stop exercising if you feel unwell and consult a qualified clinician when needed.',
              style: UiTextStyle.caption,
              color: NeuroFitUiTokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  double get _screenBottomInset => widget.showNavigationBar
      ? NeuroFitUiSpace.navContentInset
      : NeuroFitUiSpace.s4;

  Widget _loadingState() => UiScreen(
        bottomInset: _screenBottomInset,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiSkeletonBlock(
              width: NeuroFitUiSpace.skeletonPreviewWidth,
              height: NeuroFitUiSpace.title1Size,
            ),
            SizedBox(height: NeuroFitUiSpace.s3),
            UiSkeletonBlock(height: NeuroFitUiSpace.avatarHome),
            SizedBox(height: NeuroFitUiSpace.sectionGap),
            UiSkeletonBlock(height: NeuroFitUiSpace.previewHeight),
            SizedBox(height: NeuroFitUiSpace.s3),
            UiSkeletonBlock(height: NeuroFitUiSpace.buttonHeight),
            SizedBox(height: NeuroFitUiSpace.sectionGap),
            UiSkeletonBlock(height: NeuroFitUiSpace.navHeight),
          ],
        ),
      );

  ReadinessScore? _todayScore(
    ReadinessScore? providerScore,
    List<ReadinessScore> history,
    DateTime todayUtc,
  ) {
    final today = _dayKey(todayUtc);
    if (providerScore?.score != null &&
        _dayKey(providerScore!.date.toUtc()) == today) {
      return providerScore;
    }
    for (final entry in history) {
      if (entry.score != null && _dayKey(entry.date.toUtc()) == today) {
        return entry;
      }
    }
    return null;
  }

  String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _count(int value) => value == 0 ? '—' : '$value';

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstName(String displayName) {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _initials(String displayName) {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'N';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  void _navigateTab(BuildContext context, String tab) {
    switch (tab) {
      case 'Home':
        break;
      case 'Workouts':
        Navigator.pushNamed(context, AppRoutes.workout);
        break;
      case 'Activity':
        Navigator.pushNamed(context, AppRoutes.training);
        break;
      case 'Profile':
        Navigator.pushNamed(context, AppRoutes.profile);
        break;
    }
  }
}
