import '../models/readiness_score.dart';
import '../models/workout_session.dart';

/// Stable operation entity key makes importing the same archived session
/// idempotent across progress-screen reloads and app restarts.
String legacyWorkoutEntityId(WorkoutSession session) => 'legacy:${session.id}';

/// A readable title for an imported session.
///
/// The plan id was previously used as the name, so archived sessions appeared
/// in history as strings like `hiit_strength_02`.
String legacyWorkoutName(String workoutPlanId) {
  final cleaned = workoutPlanId.replaceAll(RegExp(r'[_\-]+'), ' ').trim();
  if (cleaned.isEmpty) return 'Archived workout';
  return cleaned
      .split(RegExp(r'\s+'))
      .map((word) => word.length < 2
          ? word.toUpperCase()
          : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

/// Converts the legacy plan-session model to the operation-based training
/// entity without discarding its existing history fields.
Map<String, dynamic> legacyWorkoutFields(WorkoutSession session) => {
      'source': 'legacy_archive',
      'legacySessionId': session.id,
      'workoutPlanId': session.workoutPlanId,
      'name': legacyWorkoutName(session.workoutPlanId),
      // No routine is created for an archived session, so it carries no
      // routineId: the previous `legacy-plan:<id>` pointed at a routine that
      // does not exist, and every reader had to tolerate the dangling link.
      'date': session.startTime.toIso8601String(),
      // An archived session is history. One left "active" by an app that was
      // closed mid-workout would otherwise import as permanently unfinished
      // and keep being picked as the current session.
      'finished': true,
      'completionStatus': session.status,
      'finishedAt': (session.endTime ?? session.startTime).toIso8601String(),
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

/// Rehydrates a readiness score from the canonical operation entity.
///
/// Returns null when the record carries no usable date, so a malformed row is
/// skipped rather than failing the whole history.
ReadinessScore? readinessScoreFromTrainingRecord(Map<String, dynamic> record) {
  final date = DateTime.tryParse('${record['date'] ?? ''}');
  if (date == null) return null;
  return ReadinessScore.fromJson({
    'date': date.toIso8601String(),
    'score': record['score'],
    'hrv': record['hrv'],
    'restingHr': record['restingHr'],
    'sleepHours': record['sleepHours'],
    'stressLevel': record['stressLevel'],
    'recoveryQuality': record['recoveryQuality'],
    'recommendation': record['recommendation'] ?? '',
    'signalsUsed': record['signalsUsed'],
    'signalsMissing': record['signalsMissing'],
  });
}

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
    // An imported session keeps the status it had when it was archived;
    // anything else is finished-means-completed as before.
    status: record['completionStatus'] as String? ??
        (record['abandoned'] == true
            ? 'abandoned'
            : record['finished'] == true
                ? 'completed'
                : 'active'),
    caloriesBurned: (record['caloriesBurned'] as num?)?.toInt(),
    averageHeartRate: (record['averageHeartRate'] as num?)?.toInt(),
    formCorrections: (record['formCorrections'] as num?)?.toInt() ?? 0,
    completedExercises: completedExercises,
    notes: record['notes'] as String?,
  );
}
