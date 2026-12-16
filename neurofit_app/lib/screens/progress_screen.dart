import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/readiness_score.dart';
import '../providers/auth_provider.dart';
import '../providers/health_provider.dart';
import '../theme/neurofit_theme.dart';
import '../training/training_screen.dart';
import '../training/training_store.dart';
import '../widgets/design_system_components.dart';

/// Activity history sourced only from the canonical local TrainingStore.
/// The parent navigation shell supplies the shared five-slot bar with Activity
/// selected; this screen intentionally does not add a second navigation bar.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  static const _filters = ['All', 'Sessions', 'Readiness', 'Form Checks'];

  String _filter = 'All';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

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
      if (!mounted) return;
      setState(() => _loading = false);

      // Sync only the TrainingStore operation log in the background. The
      // displayed rows remain the store's canonical local materialized view.
      unawaited(store.autoSync());
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Your activity history could not be loaded. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TrainingStore>();
    final health = context.watch<HealthProvider>();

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
                        : _activityView(store, health),
          ),
        ),
      ),
    );
  }

  Widget _loadingView() => const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            NeuroFitUiSpace.screenPadding,
            NeuroFitUiSpace.s4,
            NeuroFitUiSpace.screenPadding,
            NeuroFitUiSpace.navContentInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UiText('Activity', style: UiTextStyle.display),
              SizedBox(height: NeuroFitUiSpace.s1),
              UiSkeletonBlock(
                  width: NeuroFitUiSpace.activitySkeletonTitleWidth),
              SizedBox(height: NeuroFitUiSpace.s3),
              UiSkeletonBlock(
                width: NeuroFitUiSpace.activitySkeletonFilterWidth,
                height: NeuroFitUiSpace.activitySkeletonFilterHeight,
              ),
              SizedBox(height: NeuroFitUiSpace.s2),
              UiSkeletonBlock(width: NeuroFitUiSpace.activitySkeletonCardWidth),
              SizedBox(height: NeuroFitUiSpace.s4),
              UiSkeletonBlock(
                  height: NeuroFitUiSpace.activitySkeletonStatsHeight),
              SizedBox(height: NeuroFitUiSpace.s4),
              UiSkeletonBlock(
                  height: NeuroFitUiSpace.activitySkeletonHeroHeight),
              SizedBox(height: NeuroFitUiSpace.s4),
              UiSkeletonBlock(
                  height: NeuroFitUiSpace.activitySkeletonRowHeight),
              SizedBox(height: NeuroFitUiSpace.s3),
              UiSkeletonBlock(
                  height: NeuroFitUiSpace.activitySkeletonRowHeight),
            ],
          ),
        ),
      );

  Widget _errorView() => SafeArea(
        child: UiScreen(
          child: UiErrorState(
            title: 'Activity unavailable',
            help: _error ?? 'Your local activity history could not be loaded.',
            onRetry: _load,
          ),
        ),
      );

  Widget _activityView(TrainingStore store, HealthProvider health) {
    final sessions = store.rows('session');
    final readiness = store.readinessHistory();
    final formChecks =
        store.formHistory(limit: store.rows('form_event').length);
    final allRecords = _makeRecords(sessions, readiness, formChecks);
    final filtered = allRecords
        .where((record) => _filter == 'All' || record.kind.label == _filter)
        .toList();

    final completedSessions = sessions
        .where((session) =>
            session['finished'] == true && session['abandoned'] != true)
        .length;
    final totalSessions = sessions.length;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            NeuroFitUiSpace.screenPadding,
            NeuroFitUiSpace.s4,
            NeuroFitUiSpace.screenPadding,
            NeuroFitUiSpace.navContentInset,
          ),
          children: [
            const UiText('Activity', style: UiTextStyle.display),
            const SizedBox(height: NeuroFitUiSpace.s1),
            UiText(
              '${allRecords.length} local history records',
              style: UiTextStyle.caption,
              color: NeuroFitUiTokens.inkMuted,
            ),
            const SizedBox(height: NeuroFitUiSpace.s3),
            Wrap(
              spacing: NeuroFitUiSpace.s2,
              runSpacing: NeuroFitUiSpace.s2,
              children: [
                UiBadge(
                  label: health.isConnected
                      ? 'Health Connect Connected'
                      : 'Health Connect Disconnected',
                  icon: health.isConnected
                      ? Icons.favorite_outline_rounded
                      : Icons.heart_broken_outlined,
                ),
                UiBadge(
                  label: _syncStatus(store),
                  icon: store.isOfflineAccount
                      ? Icons.cloud_off_outlined
                      : store.syncing
                          ? Icons.sync_rounded
                          : Icons.cloud_done_outlined,
                ),
              ],
            ),
            const SizedBox(height: NeuroFitUiSpace.s5),
            UiDarkStatsCard(
              stats: [
                (value: _count(completedSessions), label: 'Completed sessions'),
                (value: _count(readiness.length), label: 'Readiness days'),
                (value: _count(formChecks.length), label: 'Form checks'),
              ],
              progress: totalSessions == 0
                  ? 0
                  : (completedSessions / totalSessions).clamp(0.0, 1.0),
              progressLabel: totalSessions == 0
                  ? 'No session records yet'
                  : '$completedSessions of $totalSessions sessions completed',
              actionLabel: 'Sync',
              onAction: store.isOfflineAccount ? null : store.autoSync,
            ),
            const SizedBox(height: NeuroFitUiSpace.s5),
            Wrap(
              spacing: NeuroFitUiSpace.s2,
              runSpacing: NeuroFitUiSpace.s2,
              children: [
                for (final filter in _filters)
                  UiChip(
                    label: filter,
                    selected: _filter == filter,
                    onTap: () => setState(() => _filter = filter),
                  ),
              ],
            ),
            const SizedBox(height: NeuroFitUiSpace.s4),
            if (allRecords.isEmpty)
              UiEmptyState(
                title: 'No activity recorded yet',
                help: health.isConnected
                    ? 'Readiness, workouts, and form checks saved on this device will appear here.'
                    : 'Health Connect is disconnected. Workout and form history saved on this device will appear here.',
                action: 'Browse workouts',
                onAction: () => Navigator.pushNamed(context, AppRoutes.workout),
                icon: Icons.insights_outlined,
              )
            else if (filtered.isEmpty)
              UiEmptyState(
                title: 'No ${_filter.toLowerCase()} yet',
                help:
                    'Try another filter or keep training to build your history.',
                action: 'Show all activity',
                onAction: () => setState(() => _filter = 'All'),
                icon: Icons.filter_list_rounded,
              )
            else ...[
              UiText(
                _filter == 'All' ? 'Recent activity' : _filter,
                style: UiTextStyle.title2,
              ),
              const SizedBox(height: NeuroFitUiSpace.s3),
              for (final record in filtered.take(100)) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: NeuroFitUiSpace.s2),
                  child: _activityCard(context, store, record),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _activityCard(
      BuildContext context, TrainingStore store, _ActivityRecord record) {
    return UiSurfaceCard(
      onTap: record.kind == _ActivityKind.session
          ? () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => SessionScreen(
                    routineId: '${record.data['routineId'] ?? ''}',
                    sessionId: '${record.data['id'] ?? ''}',
                  ),
                ),
              )
          : null,
      padding: const EdgeInsets.all(NeuroFitUiSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: NeuroFitUiSpace.touchTarget,
            height: NeuroFitUiSpace.touchTarget,
            decoration: BoxDecoration(
              color: NeuroFitUiTokens.surface,
              borderRadius: BorderRadius.circular(NeuroFitUiRadius.md),
            ),
            child: Icon(record.kind.icon, color: NeuroFitUiTokens.ink),
          ),
          const SizedBox(width: NeuroFitUiSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText(record.title,
                    style: UiTextStyle.bodyStrong, maxLines: 2),
                const SizedBox(height: NeuroFitUiSpace.s1),
                UiText(record.subtitle,
                    style: UiTextStyle.caption,
                    color: NeuroFitUiTokens.inkMuted,
                    maxLines: 3),
                const SizedBox(height: NeuroFitUiSpace.s1),
                UiText(_formatDate(record.date),
                    style: UiTextStyle.caption,
                    color: NeuroFitUiTokens.inkMuted),
              ],
            ),
          ),
          if (record.kind == _ActivityKind.session)
            const Icon(Icons.chevron_right_rounded,
                color: NeuroFitUiTokens.inkMuted),
        ],
      ),
    );
  }

  List<_ActivityRecord> _makeRecords(
    List<Record> sessions,
    List<ReadinessScore> readiness,
    List<Record> formChecks,
  ) {
    final records = <_ActivityRecord>[
      for (final session in sessions)
        if (_date(session['date']) case final date?)
          _ActivityRecord(
            kind: _ActivityKind.session,
            date: date,
            title: '${session['name'] ?? 'Workout session'}',
            subtitle: _sessionSummary(session, context.read<TrainingStore>()),
            data: session,
          ),
      for (final score in readiness)
        _ActivityRecord(
          kind: _ActivityKind.readiness,
          date: score.date,
          title: 'Readiness · ${score.score ?? '—'}',
          subtitle: _readinessSummary(score),
          data: score.toJson(),
        ),
      for (final formCheck in formChecks)
        if (_date(formCheck['recordedAt']) case final date?)
          _ActivityRecord(
            kind: _ActivityKind.formCheck,
            date: date,
            title:
                '${formCheck['exerciseName'] ?? 'Exercise'} · ${formCheck['issue'] ?? 'Form check'}',
            subtitle:
                '${formCheck['correction'] ?? 'No correction details recorded.'} · ${formCheck['severity'] ?? 'Info'}',
            data: formCheck,
          ),
    ];
    records.sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  String _sessionSummary(Record session, TrainingStore store) {
    final sets = store.sets(session).length;
    final status = session['abandoned'] == true
        ? 'Abandoned'
        : session['finished'] == true
            ? 'Completed'
            : 'In progress';
    final snapshot = session['snapshot'];
    final exerciseCount = snapshot is List ? snapshot.length : 0;
    final details = sets > 0 ? '$sets sets logged' : '$exerciseCount exercises';
    return '$status · $details';
  }

  String _readinessSummary(ReadinessScore score) {
    final used = score.signalsUsed.isEmpty
        ? 'No measured signals'
        : 'Used: ${score.signalsUsed.join(', ')}';
    final missing = score.signalsMissing.isEmpty
        ? ''
        : ' · Missing: ${score.signalsMissing.join(', ')}';
    return '${score.category} · $used$missing';
  }

  String _syncStatus(TrainingStore store) {
    if (store.isOfflineAccount) return 'Local Mode';
    if (store.syncing) return 'Syncing';
    final message = store.syncMessage?.toLowerCase() ?? '';
    if (message.contains('saved on this phone') || message.contains('sync:')) {
      return 'Saved locally · Sync unavailable';
    }
    if (message.contains('conflict')) return 'Sync review needed';
    if (message.contains('synchronized')) return 'Synced';
    if (store.pending > 0) return '${store.pending} changes pending';
    return 'No pending sync changes';
  }

  String _count(int value) => value == 0 ? '—' : '$value';

  DateTime? _date(Object? value) => DateTime.tryParse('$value');

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final dateLabel = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
            ? 'Yesterday'
            : '${local.month}/${local.day}/${local.year}';
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$dateLabel · $hour:$minute $period';
  }
}

enum _ActivityKind {
  session('Sessions', Icons.fitness_center_outlined),
  readiness('Readiness', Icons.insights_outlined),
  formCheck('Form Checks', Icons.accessibility_new_rounded);

  const _ActivityKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _ActivityRecord {
  const _ActivityRecord({
    required this.kind,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.data,
  });

  final _ActivityKind kind;
  final DateTime date;
  final String title;
  final String subtitle;
  final Record data;
}
