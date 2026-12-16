import '../utils/json_helpers.dart';

class WorkoutSession {
  final String id;
  final String workoutPlanId;
  final String userId;
  final DateTime startTime;
  final DateTime? endTime;
  final String status;
  final int? caloriesBurned;
  final int? averageHeartRate;
  final int formCorrections;
  final List<CompletedExercise> completedExercises;
  final String? notes;

  WorkoutSession({
    required this.id,
    required this.workoutPlanId,
    this.userId = 'local-user',
    required this.startTime,
    this.endTime,
    required this.status,
    required this.caloriesBurned,
    required this.averageHeartRate,
    required this.formCorrections,
    required this.completedExercises,
    this.notes,
  });

  Duration get duration =>
      endTime != null ? endTime!.difference(startTime) : Duration.zero;

  Map<String, dynamic> toJson() => {
        'id': id,
        'workoutPlanId': workoutPlanId,
        'userId': userId,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'status': status,
        'caloriesBurned': caloriesBurned,
        'averageHeartRate': averageHeartRate,
        'formCorrections': formCorrections,
        'completedExercises':
            completedExercises.map((e) => e.toJson()).toList(),
        'notes': notes,
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) => WorkoutSession(
        id: json['id'],
        workoutPlanId: pickString(json, ['workoutPlanId', 'workout_plan_id']),
        userId: pickString(json, ['userId', 'user_id'], fallback: 'local-user'),
        startTime:
            DateTime.parse(pickString(json, ['startTime', 'start_time'])),
        endTime: json['endTime'] != null
            ? DateTime.parse(json['endTime'])
            : (json['end_time'] != null
                ? DateTime.parse(json['end_time'])
                : null),
        status: json['status'],
        caloriesBurned:
            ((json['caloriesBurned'] ?? json['calories_burned']) as num?)
                ?.toInt(),
        averageHeartRate:
            ((json['averageHeartRate'] ?? json['average_heart_rate']) as num?)
                ?.toInt(),
        formCorrections: pickInt(json, ['formCorrections', 'form_corrections']),
        completedExercises: ((json['completedExercises'] ??
                json['completed_exercises']) as List)
            .map((e) => CompletedExercise.fromJson(e))
            .toList(),
        notes: json['notes'],
      );
}

class CompletedExercise {
  final String exerciseId;
  final int completedSets;
  final int completedReps;
  final bool? formCorrect;
  final List<String> corrections;

  CompletedExercise({
    required this.exerciseId,
    required this.completedSets,
    required this.completedReps,
    required this.formCorrect,
    required this.corrections,
  });

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'completedSets': completedSets,
        'completedReps': completedReps,
        'formCorrect': formCorrect,
        'corrections': corrections,
      };

  factory CompletedExercise.fromJson(Map<String, dynamic> json) =>
      CompletedExercise(
        exerciseId: pickString(json, ['exerciseId', 'exercise_id']),
        completedSets: pickInt(json, ['completedSets', 'completed_sets']),
        completedReps: pickInt(json, ['completedReps', 'completed_reps']),
        formCorrect: json['formCorrect'] ?? json['form_correct'],
        corrections:
            List<String>.from(json['corrections'] ?? json['corrections'] ?? []),
      );
}
