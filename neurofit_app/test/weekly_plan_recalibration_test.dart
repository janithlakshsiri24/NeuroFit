import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/training/weekly_plan_recalibration.dart';

ReadinessScore score(DateTime date, int? value) => ReadinessScore(
      date: date,
      score: value,
      hrv: value == null ? null : 50,
      restingHr: value == null ? null : 60,
      sleepHours: value == null ? null : 8,
      stressLevel: null,
      recoveryQuality: value?.toDouble(),
      recommendation: '',
    );

void main() {
  final now = DateTime(2026, 12, 16, 12); // Wednesday

  test('missing or stale readiness leaves the weekly plan unchanged', () {
    final result = recalibrateWeeklyPlan(
      routines: [
        {'id': 'thu', 'weekday': 4, 'deload': false}
      ],
      sessions: const [],
      readiness: [score(DateTime(2026, 12, 1), 20)],
      now: now,
    );

    expect(result.changed, isFalse);
    expect(result.adjustments, isEmpty);
    expect(result.readinessDays, 0);
    expect(result.reason, contains('unchanged'));
  });

  test('low readiness substitutes only unfinished future sessions', () {
    final routines = [
      {'id': 'wed', 'weekday': 3, 'deload': false},
      {'id': 'thu', 'weekday': 4, 'deload': false},
    ];
    final sessions = [
      {
        'id': 'done',
        'routineId': 'wed',
        'date': DateTime(2026, 12, 16, 9).toIso8601String(),
        'finished': true,
      }
    ];
    final result = recalibrateWeeklyPlan(
      routines: routines,
      sessions: sessions,
      readiness: [
        score(DateTime(2026, 12, 14), 30),
        score(DateTime(2026, 12, 15), 35),
        score(DateTime(2026, 12, 16), 35),
      ],
      now: now,
    );

    expect(result.changed, isTrue);
    expect(result.completedSessions, 1);
    expect(result.adjustments, hasLength(1));
    expect(result.adjustments.single['routineId'], 'thu');
    expect(result.adjustments.single['fields'],
        containsPair('intensity', 'Recovery'));
    expect(result.adjustments.single['fields'], containsPair('deload', true));
    expect(result.adjustments.single['reason'], contains('readiness averaged'));
    expect(sessions.single['finished'], isTrue);
  });

  test('elevated completed workload recommends a deload with a reason', () {
    final result = recalibrateWeeklyPlan(
      routines: [
        {'id': 'thu', 'weekday': 4, 'deload': false}
      ],
      sessions: [
        {
          'id': 'this-week',
          'routineId': 'wed',
          'date': DateTime(2026, 12, 16, 9).toIso8601String(),
          'finished': true,
          'snapshot': [
            {'exerciseId': 'squat', 'sets': 3, 'reps': 10}
          ],
          'set:one': {'exerciseId': 'squat', 'weight': 100, 'reps': 10},
        },
        {
          'id': 'last-week',
          'routineId': 'wed',
          'date': DateTime(2026, 12, 9, 9).toIso8601String(),
          'finished': true,
          'snapshot': [
            {'exerciseId': 'squat', 'sets': 3, 'reps': 10}
          ],
          'set:one': {'exerciseId': 'squat', 'weight': 20, 'reps': 10},
        }
      ],
      readiness: [score(DateTime(2026, 12, 16), 70)],
      now: now,
    );

    expect(result.workloadRatio, greaterThanOrEqualTo(1.5));
    expect(result.adjustments.single['fields'], containsPair('deload', true));
    expect(result.adjustments.single['reason'], contains('prior week'));
  });

  test('high readiness restores deload only when workload is not elevated', () {
    final result = recalibrateWeeklyPlan(
      routines: [
        {'id': 'thu', 'weekday': 4, 'deload': true}
      ],
      sessions: [
        {
          'date': DateTime(2026, 12, 16, 9).toIso8601String(),
          'finished': true,
          'snapshot': [
            {'exerciseId': 'squat', 'sets': 3, 'reps': 10}
          ],
          'set:one': {'exerciseId': 'squat', 'weight': 20, 'reps': 10},
        },
        {
          'date': DateTime(2026, 12, 9, 9).toIso8601String(),
          'finished': true,
          'snapshot': [
            {'exerciseId': 'squat', 'sets': 3, 'reps': 10}
          ],
          'set:one': {'exerciseId': 'squat', 'weight': 20, 'reps': 10},
        }
      ],
      readiness: [score(DateTime(2026, 12, 16), 85)],
      now: now,
    );

    expect(result.adjustments.single['fields'], containsPair('deload', false));
    expect(result.adjustments.single['reason'], contains('restored'));
  });

  test('high readiness alone does not clear deload when load history is absent',
      () {
    final result = recalibrateWeeklyPlan(
      routines: [
        {'id': 'thu', 'weekday': 4, 'deload': true}
      ],
      sessions: const [],
      readiness: [score(DateTime(2026, 12, 16), 85)],
      now: now,
    );

    expect(result.changed, isFalse);
    expect(result.adjustments, isEmpty);
    expect(result.reason, contains('history is incomplete'));
  });
}
