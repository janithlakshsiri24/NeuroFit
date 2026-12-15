import '../models/workout_session.dart';

/// Stable operation entity key makes importing the same archived session
/// idempotent across progress-screen reloads and app restarts.
String legacyWorkoutEntityId(WorkoutSession session) => 'legacy:${session.id}';

/// Converts the legacy plan-session model to the operation-based training
/// entity without discarding its existing history fields.
Map<String, dynamic> legacyWorkoutFields(WorkoutSession session) => {
      'source': 'legacy_archive',
      'legacySessionId': session.id,
      'workoutPlanId': session.workoutPlanId,
      'name': session.workoutPlanId,
      'date': session.startTime.toIso8601String(),
      'finished': session.status == 'completed',
      'finishedAt': session.endTime?.toIso8601String(),
      'caloriesBurned': session.caloriesBurned,
      'averageHeartRate': session.averageHeartRate,
      'formCorrections': session.formCorrections,
      'notes': session.notes,
      'snapshot': session.completedExercises
          .map((exercise) => {
                'exerciseId': exercise.exerciseId,
                'sets': exercise.completedSets,
                'reps': exercise.completedReps,
              })
          .toList(),
      'completedExercises': session.completedExercises
          .map((exercise) => exercise.toJson())
          .toList(),
    };

/// Rehydrates catalog workout history from the canonical operation entity.
WorkoutSession? workoutSessionFromTrainingRecord(
    Map<String, dynamic> record, String userId) {
  final start = DateTime.tryParse('${record['date'] ?? ''}');
  if (start == null) return null;
  final rawExercises = record['completedExercises'];
  final completedExercises = rawExercises is List
      ? rawExercises
          .whereType<Map>()
          .map((value) =>
              CompletedExercise.fromJson(Map<String, dynamic>.from(value)))
          .toList()
      : <CompletedExercise>[];
  return WorkoutSession(
    id: '${record['id'] ?? ''}',
    workoutPlanId: '${record['workoutPlanId'] ?? record['routineId'] ?? ''}',
    userId: userId,
    startTime: start,
    endTime: DateTime.tryParse('${record['finishedAt'] ?? ''}'),
    status: record['finished'] == true ? 'completed' : 'active',
    caloriesBurned: (record['caloriesBurned'] as num?)?.toInt() ?? 0,
    averageHeartRate: (record['averageHeartRate'] as num?)?.toInt() ?? 0,
    formCorrections: (record['formCorrections'] as num?)?.toInt() ?? 0,
    completedExercises: completedExercises,
    notes: record['notes'] as String?,
  );
}
