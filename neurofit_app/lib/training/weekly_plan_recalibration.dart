import 'dart:math' as math;

import '../models/readiness_score.dart';

/// A transparent recommendation for the unfinished portion of a training week.
/// This is a scheduling heuristic, not a medical or physiological assessment.
class WeeklyPlanRecalibration {
  const WeeklyPlanRecalibration({
    required this.changed,
    required this.reason,
    required this.readinessDays,
    required this.completedSessions,
    required this.weeklySessionTarget,
    required this.workloadRatio,
    this.adjustments = const [],
  });

  final bool changed;
  final String reason;
  final int readinessDays;
  final int completedSessions;
  final int weeklySessionTarget;
  final double? workloadRatio;
  final List<Map<String, dynamic>> adjustments;
}

/// Recalibrates only future, unfinished routines. Completed sessions remain
/// historical records and are never changed by this function.
WeeklyPlanRecalibration recalibrateWeeklyPlan({
  required List<Map<String, dynamic>> routines,
  required List<Map<String, dynamic>> sessions,
  required List<ReadinessScore> readiness,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final startOfToday = DateTime(today.year, today.month, today.day);
  final weekStart = DateTime(today.year, today.month, today.day)
      .subtract(Duration(days: today.weekday - DateTime.monday));
  final nextWeekStart = weekStart.add(const Duration(days: 7));
  final recent = readiness.where((entry) {
    final date = DateTime(entry.date.year, entry.date.month, entry.date.day);
    return entry.score != null &&
        !date.isBefore(startOfToday.subtract(const Duration(days: 6))) &&
        !date.isAfter(startOfToday);
  }).toList();
  if (recent.isEmpty) {
    return const WeeklyPlanRecalibration(
      changed: false,
      reason:
          'No readiness scores from the last 7 days; weekly plan unchanged.',
      readinessDays: 0,
      completedSessions: 0,
      weeklySessionTarget: 0,
      workloadRatio: null,
    );
  }

  final averageReadiness =
      recent.map((entry) => entry.score!).reduce((a, b) => a + b) /
          recent.length;
  final weekSessions = sessions.where((session) {
    final date = DateTime.tryParse('${session['date'] ?? ''}');
    return date != null &&
        !date.isBefore(weekStart) &&
        date.isBefore(nextWeekStart);
  }).toList();
  final completed =
      weekSessions.where((session) => session['finished'] == true).length;
  final target = routines.length;
  final load = _weeklyLoad(weekSessions);
  final priorLoad = _weeklyLoad(sessions.where((session) {
    final date = DateTime.tryParse('${session['date'] ?? ''}');
    return date != null &&
        !date.isBefore(weekStart.subtract(const Duration(days: 7))) &&
        date.isBefore(weekStart);
  }));
  final ratio = priorLoad <= 0 ? null : load / priorLoad;

  String? adjustment;
  if (averageReadiness < 40) {
    adjustment = 'recovery';
  } else if (averageReadiness < 60 || (ratio != null && ratio >= 1.5)) {
    adjustment = 'deload';
  } else if (averageReadiness >= 80 && ratio != null && ratio <= 1.1) {
    adjustment = 'normal';
  }

  if (adjustment == null) {
    return WeeklyPlanRecalibration(
      changed: false,
      reason: ratio != null && ratio >= 1.5
          ? 'Recent training load is elevated; keep the plan and avoid adding volume.'
          : ratio == null
              ? 'Training-load history is incomplete; kept the current plan and used readiness only.'
              : 'Recent readiness and workload support the current weekly plan.',
      readinessDays: recent.length,
      completedSessions: completed,
      weeklySessionTarget: target,
      workloadRatio: ratio,
    );
  }

  final futureRoutines = routines.where((routine) {
    final weekday = routine['weekday'];
    if (weekday is! num || weekday < 1 || weekday > 7) return false;
    final scheduled = weekStart.add(Duration(days: weekday.toInt() - 1));
    if (scheduled.isBefore(startOfToday)) return false;
    final hasFinishedSession = weekSessions.any((session) =>
        session['routineId'] == routine['id'] && session['finished'] == true);
    return !hasFinishedSession;
  }).toList();

  final changes = <Map<String, dynamic>>[];
  for (final routine in futureRoutines) {
    if (adjustment == 'recovery' && routine['intensity'] != 'Recovery') {
      changes.add({
        'routineId': routine['id'],
        'fields': {'intensity': 'Recovery', 'deload': true},
        'reason': '7-day readiness averaged ${averageReadiness.round()}/100; '
            'changed this unfinished session to recovery intensity and reduced load.',
      });
    } else if (adjustment == 'deload' && routine['deload'] != true) {
      changes.add({
        'routineId': routine['id'],
        'fields': {'deload': true},
        'reason': ratio != null && ratio >= 1.5
            ? 'Completed workload is ${ratio.toStringAsFixed(1)}× the prior week; '
                'reduced the load for this unfinished session.'
            : '7-day readiness averaged ${averageReadiness.round()}/100; '
                'reduced the load for this unfinished session.',
      });
    } else if (adjustment == 'normal' && routine['deload'] == true) {
      changes.add({
        'routineId': routine['id'],
        'fields': {'deload': false},
        'reason': 'Readiness averaged ${averageReadiness.round()}/100 and '
            'completed load is not elevated; restored this unfinished session.',
      });
    }
  }

  final reason = changes.isEmpty
      ? 'No unfinished sessions needed adjustment; completed sessions were preserved.'
      : '${changes.length} unfinished session(s) adjusted. Completed sessions were preserved.';
  return WeeklyPlanRecalibration(
    changed: changes.isNotEmpty,
    reason: reason,
    readinessDays: recent.length,
    completedSessions: completed,
    weeklySessionTarget: target,
    workloadRatio: ratio,
    adjustments: changes,
  );
}

double _weeklyLoad(Iterable<Map<String, dynamic>> sessions) {
  var total = 0.0;
  for (final session in sessions) {
    if (session['finished'] != true) continue;
    final snapshot = session['snapshot'];
    if (snapshot is! List) continue;
    for (final item in snapshot.whereType<Map>()) {
      final sets = (item['sets'] as num?)?.toDouble() ?? 0;
      final reps = (item['reps'] as num?)?.toDouble() ?? 1;
      final logged = session.entries
          .where((entry) => entry.key.startsWith('set:') && entry.value is Map)
          .map((entry) => entry.value as Map)
          .where((set) => set['exerciseId'] == item['exerciseId'])
          .fold<double>(0, (sum, set) {
        final weight = (set['weight'] as num?)?.toDouble() ?? 0;
        final setReps = (set['reps'] as num?)?.toDouble() ?? reps;
        return sum + math.max(0, weight) * math.max(1, setReps);
      });
      total += logged > 0 ? logged : sets * reps;
    }
  }
  return total;
}
