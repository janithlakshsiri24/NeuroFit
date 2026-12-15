import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/providers/workout_provider.dart';
import 'package:neurofit_app/models/readiness_score.dart';

void main() {
  for (final score in [0, 39, 40, 59]) {
    testWidgets('offline recovery plan at score $score', (tester) async {
      // Widget tests reject HTTP requests, exercising the API-failure fallback.
      final provider = WorkoutProvider();
      await provider.fetchDailyWorkout(ReadinessScore(
        date: DateTime(2026), score: score, hrv: 30, restingHr: 65,
        sleepHours: 5, stressLevel: 50, recoveryQuality: score.toDouble(),
        recommendation: 'Recovery',
      ));
      final plan = provider.todaysWorkout!;
      expect(plan.name, score < 40 ? 'Active Recovery' : 'Light Mobility');
      expect(plan.durationMinutes, score < 40 ? 20 : 25);
      expect(plan.exercises.map((e) => e.id).toList(),
          score < 40 ? ['ex8'] : ['ex6', 'ex7', 'ex8']);
      expect(plan.exercises.last.sets, 1);
      expect(plan.exercises.last.durationSeconds, 60);
      expect(plan.readinessThresholdMin, score < 40 ? 0 : 40);
      expect(plan.readinessThresholdMax, score < 40 ? 39 : 59);
      expect(provider.isLoading, false);
      provider.dispose();
    });
  }
}
