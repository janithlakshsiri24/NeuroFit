import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/exercise_guidance_service.dart';
import 'exercise_guidance_viewer.dart';

/// Compatibility route name retained for existing callers. The screen now
/// shows local exercise instructions and images instead of an embedded video.
class GuidanceVideoScreen extends StatelessWidget {
  const GuidanceVideoScreen({
    super.key,
    required this.exerciseName,
    this.fallbackExercise,
  });

  final String exerciseName;
  final Exercise? fallbackExercise;

  @override
  Widget build(BuildContext context) => FutureBuilder<ExerciseGuidance>(
        future: ExerciseGuidanceService.load(
          exerciseName,
          fallbackExercise: fallbackExercise,
        ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: Text(exerciseName)),
              body: const Center(
                child: Text('Exercise guidance could not be loaded.'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return Scaffold(
              appBar: AppBar(title: Text(exerciseName)),
              body: const Center(child: CircularProgressIndicator()),
            );
          }
          return ExerciseGuidanceViewer(guidance: snapshot.data!);
        },
      );
}
