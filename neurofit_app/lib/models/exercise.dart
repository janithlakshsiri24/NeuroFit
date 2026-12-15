import '../utils/json_helpers.dart';

class Exercise {
  final String id;
  final String name;
  final String description;
  final String muscleGroup;
  final String difficulty;
  final int sets;
  final int reps;
  final int durationSeconds;
  final String videoTutorialId;
  final List<String> formTips;
  final String category;

  Exercise({
    required this.id,
    required this.name,
    required this.description,
    required this.muscleGroup,
    required this.difficulty,
    required this.sets,
    required this.reps,
    required this.durationSeconds,
    required this.videoTutorialId,
    required this.formTips,
    required this.category,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'muscleGroup': muscleGroup,
        'difficulty': difficulty,
        'sets': sets,
        'reps': reps,
        'durationSeconds': durationSeconds,
        'videoTutorialId': videoTutorialId,
        'formTips': formTips,
        'category': category,
      };

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'],
        name: json['name'],
        description: pickString(json, ['description']),
        muscleGroup: pickString(json, ['muscleGroup', 'muscle_group']),
        difficulty: json['difficulty'],
        sets: pickInt(json, ['sets']),
        reps: pickInt(json, ['reps']),
        durationSeconds: pickInt(json, ['durationSeconds', 'duration_seconds']),
        videoTutorialId:
            pickString(json, ['videoTutorialId', 'video_tutorial_id']),
        formTips: (json['formTips'] as List?)
                ?.cast<String>() ??
            (json['form_tips'] as List?)?.cast<String>() ?? [],
        category: json['category'],
      );
}
