// Proposal conformance: the critical-readiness safety floor and the four
// proposal-named readiness categories, on the client side.
//
// Appendix E requires that a critically low readiness is never answered with
// loaded or high-intensity training. The offline fallback plan satisfied this
// only incidentally, because its lowest band happened to start at 39. These
// tests pin the rule itself so that retuning the bands cannot remove it
// silently, and mirror backend tests/test_readiness_safety_rule.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/readiness_score.dart';
import 'package:neurofit_app/providers/workout_provider.dart';

ReadinessScore _readiness(int? score) => ReadinessScore(
      date: DateTime(2026),
      score: score,
      hrv: 30,
      restingHr: 65,
      sleepHours: 5,
      stressLevel: 50,
      recoveryQuality: score?.toDouble(),
      recommendation: 'Recovery',
    );

void main() {
  group('critical readiness safety floor', () {
    // Widget tests reject HTTP requests, so this exercises the offline
    // fallback, which is the path a critically low score actually takes when
    // the device is offline.
    for (final score in [0, 1, 12, 24]) {
      testWidgets('score $score below the threshold yields active recovery',
          (tester) async {
        final provider = WorkoutProvider();
        await provider.fetchDailyWorkout(_readiness(score));
        final plan = provider.todaysWorkout!;
        expect(plan.name, 'Active Recovery');
        expect(plan.intensity, 'Low');
        expect(plan.durationMinutes, 20);
        provider.dispose();
      });
    }

    testWidgets('an unknown readiness prescribes nothing at all',
        (tester) async {
      // Safer than the floor: with no readiness signal the provider declines
      // to invent a plan rather than guessing an intensity.
      final provider = WorkoutProvider();
      await provider.fetchDailyWorkout(_readiness(null));
      expect(provider.todaysWorkout, isNull);
      expect(provider.isLoading, false);
      provider.dispose();
    });

    testWidgets('the floor does not suppress legitimate training',
        (tester) async {
      final provider = WorkoutProvider();
      await provider.fetchDailyWorkout(_readiness(85));
      expect(provider.todaysWorkout!.intensity, 'High');
      provider.dispose();
    });

    test('the client threshold matches the backend engine', () {
      // backend WorkoutEngine.CRITICAL_READINESS_THRESHOLD
      expect(WorkoutProvider.criticalReadinessThreshold, 25);
    });
  });

  group('proposal readiness categories', () {
    test('boundaries carry the proposal names', () {
      const expected = <int, List<String>>{
        100: ['Optimal', 'optimal'],
        80: ['Optimal', 'optimal'],
        79: ['Moderate', 'moderate'],
        60: ['Moderate', 'moderate'],
        59: ['Compromised', 'compromised'],
        40: ['Compromised', 'compromised'],
        39: ['Critical Recovery', 'critical_recovery'],
        0: ['Critical Recovery', 'critical_recovery'],
      };
      expected.forEach((score, names) {
        final readiness = _readiness(score);
        expect(readiness.category, names[0], reason: 'score $score label');
        expect(readiness.categorySlug, names[1], reason: 'score $score slug');
      });
    });

    test('an absent score is unavailable rather than critical', () {
      expect(_readiness(null).category, 'Unavailable');
      expect(_readiness(null).categorySlug, 'unavailable');
    });

    test('no score falls outside the four categories', () {
      const allowed = {
        'Optimal',
        'Moderate',
        'Compromised',
        'Critical Recovery',
      };
      for (var score = 0; score <= 100; score++) {
        expect(allowed, contains(_readiness(score).category),
            reason: 'score $score');
      }
    });

    test('the critical threshold sits inside critical recovery', () {
      final below = _readiness(WorkoutProvider.criticalReadinessThreshold - 1);
      expect(below.categorySlug, 'critical_recovery');
    });
  });
}
