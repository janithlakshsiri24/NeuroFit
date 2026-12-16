import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/models/workout_session.dart';
import 'package:neurofit_app/training/workout_session_adapter.dart';

void main() {
  test('legacy workout fields retain completion and exercise history', () {
    final started = DateTime(2026, 12, 10, 9);
    final finished = DateTime(2026, 12, 10, 9, 45);
    final session = WorkoutSession(
      id: 'old-session-1',
      workoutPlanId: 'plan-7',
      userId: 'user-1',
      startTime: started,
      endTime: finished,
      status: 'completed',
      caloriesBurned: 320,
      averageHeartRate: 142,
      formCorrections: 2,
      notes: 'Felt good',
      completedExercises: [
        CompletedExercise(
          exerciseId: 'squat',
          completedSets: 4,
          completedReps: 40,
          formCorrect: false,
          corrections: ['Track knees over toes'],
        ),
      ],
    );

    final fields = legacyWorkoutFields(session);
    final restored = workoutSessionFromTrainingRecord(
      {'id': 'legacy:old-session-1', ...fields},
      'user-1',
    )!;

    expect(fields['source'], 'legacy_archive');
    expect(fields['snapshot'], [
      {'exerciseId': 'squat', 'sets': 4, 'reps': 40}
    ]);
    expect(restored.id, 'legacy:old-session-1');
    expect(restored.workoutPlanId, 'plan-7');
    expect(restored.userId, 'user-1');
    expect(restored.startTime, started);
    expect(restored.endTime, finished);
    expect(restored.status, 'completed');
    expect(restored.caloriesBurned, 320);
    expect(restored.averageHeartRate, 142);
    expect(restored.formCorrections, 2);
    expect(restored.notes, 'Felt good');
    expect(restored.completedExercises.single.corrections,
        ['Track knees over toes']);
  });

  test('invalid training record dates are skipped safely', () {
    expect(workoutSessionFromTrainingRecord({'id': 'bad', 'date': 'nope'}, 'u'),
        isNull);
  });

  test('unmeasured metrics and form stay unknown after a round trip', () {
    final session = WorkoutSession(
      id: 'new',
      workoutPlanId: 'plan',
      userId: 'u',
      startTime: DateTime(2026, 12, 10),
      status: 'completed',
      caloriesBurned: null,
      averageHeartRate: null,
      formCorrections: 0,
      completedExercises: [
        CompletedExercise(
          exerciseId: 'squat',
          completedSets: 1,
          completedReps: 8,
          formCorrect: null,
          corrections: const [],
        )
      ],
    );
    final restored = workoutSessionFromTrainingRecord(
        {'id': 'new', ...legacyWorkoutFields(session)}, 'u')!;
    expect(restored.caloriesBurned, isNull);
    expect(restored.averageHeartRate, isNull);
    expect(restored.completedExercises.single.formCorrect, isNull);
  });

  test('abandoned session does not rehydrate as active', () {
    final restored = workoutSessionFromTrainingRecord({
      'id': 'abandoned',
      'date': '2026-12-10T09:00:00',
      'finished': false,
      'abandoned': true,
    }, 'u')!;
    expect(restored.status, 'abandoned');
  });

  test('legacy imports use stable per-session entity identities', () {
    WorkoutSession session(String id) => WorkoutSession(
          id: id,
          workoutPlanId: 'plan',
          userId: 'user-1',
          startTime: DateTime(2026, 12, 10),
          status: 'completed',
          caloriesBurned: 0,
          averageHeartRate: 0,
          formCorrections: 0,
          completedExercises: const [],
        );

    expect(legacyWorkoutEntityId(session('old-1')), 'legacy:old-1');
    expect(legacyWorkoutEntityId(session('old-1')),
        legacyWorkoutEntityId(session('old-1')));
    expect(legacyWorkoutEntityId(session('old-1')),
        isNot(legacyWorkoutEntityId(session('old-2'))));
  });
}
