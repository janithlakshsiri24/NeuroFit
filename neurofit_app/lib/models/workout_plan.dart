import 'exercise.dart';
import '../utils/json_helpers.dart';

/// Summary metadata for a workout program, styled after Muscle & Strength.
class WorkoutSummary {
  final String mainGoal;
  final String workoutType;
  final String trainingLevel;
  final String programDuration;
  final int daysPerWeek;
  final String timePerWorkout;
  final String equipmentRequired;
  final String targetGender;
  final List<String> recommendedSupps;

  WorkoutSummary({
    required this.mainGoal,
    required this.workoutType,
    required this.trainingLevel,
    required this.programDuration,
    required this.daysPerWeek,
    required this.timePerWorkout,
    required this.equipmentRequired,
    required this.targetGender,
    required this.recommendedSupps,
  });

  Map<String, dynamic> toJson() => {
        'mainGoal': mainGoal,
        'workoutType': workoutType,
        'trainingLevel': trainingLevel,
        'programDuration': programDuration,
        'daysPerWeek': daysPerWeek,
        'timePerWorkout': timePerWorkout,
        'equipmentRequired': equipmentRequired,
        'targetGender': targetGender,
        'recommendedSupps': recommendedSupps,
      };

  factory WorkoutSummary.fromJson(Map<String, dynamic> json) => WorkoutSummary(
        mainGoal: json['mainGoal'] ?? '',
        workoutType: json['workoutType'] ?? '',
        trainingLevel: json['trainingLevel'] ?? '',
        programDuration: json['programDuration'] ?? '',
        daysPerWeek: json['daysPerWeek'] ?? 0,
        timePerWorkout: json['timePerWorkout'] ?? '',
        equipmentRequired: json['equipmentRequired'] ?? '',
        targetGender: json['targetGender'] ?? '',
        recommendedSupps: List<String>.from(json['recommendedSupps'] ?? []),
      );
}

/// Represents a single training day within a multi-day program split.
class ProgramDay {
  final String dayTitle;
  final String focusArea;
  final List<Exercise> exercises;

  ProgramDay({
    required this.dayTitle,
    required this.focusArea,
    required this.exercises,
  });

  Map<String, dynamic> toJson() => {
        'dayTitle': dayTitle,
        'focusArea': focusArea,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory ProgramDay.fromJson(Map<String, dynamic> json) => ProgramDay(
        dayTitle: json['dayTitle'] ?? '',
        focusArea: json['focusArea'] ?? '',
        exercises: (json['exercises'] as List?)
                ?.map((e) => Exercise.fromJson(e))
                .toList() ??
            [],
      );
}

class WorkoutPlan {
  final String id;
  final String name;
  final String description;
  final String intensity;
  final int durationMinutes;
  final List<Exercise> exercises;
  final int readinessThresholdMin;
  final int readinessThresholdMax;
  final List<String> tags;
  final WorkoutSummary? summary;
  final List<ProgramDay> programDays;

  WorkoutPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.intensity,
    required this.durationMinutes,
    required this.exercises,
    required this.readinessThresholdMin,
    required this.readinessThresholdMax,
    required this.tags,
    this.summary,
    this.programDays = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'intensity': intensity,
        'durationMinutes': durationMinutes,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'readinessThresholdMin': readinessThresholdMin,
        'readinessThresholdMax': readinessThresholdMax,
        'tags': tags,
        'summary': summary?.toJson(),
        'programDays': programDays.map((d) => d.toJson()).toList(),
      };

  factory WorkoutPlan.fromJson(Map<String, dynamic> json) => WorkoutPlan(
        id: json['id'],
        name: json['name'],
        description: pickString(json, ['description']),
        intensity: json['intensity'],
        durationMinutes: pickInt(json, ['durationMinutes', 'duration_minutes']),
        exercises: (json['exercises'] as List?)
                ?.map((e) => Exercise.fromJson(e))
                .toList() ??
            [],
        readinessThresholdMin:
            pickInt(json, ['readinessThresholdMin', 'readiness_threshold_min']),
        readinessThresholdMax:
            pickInt(json, ['readinessThresholdMax', 'readiness_threshold_max']),
        tags: List<String>.from(json['tags'] ?? []),
        summary: json['summary'] != null
            ? WorkoutSummary.fromJson(json['summary'])
            : null,
        programDays: (json['programDays'] as List?)
                ?.map((d) => ProgramDay.fromJson(d))
                .toList() ??
            [],
      );
}
