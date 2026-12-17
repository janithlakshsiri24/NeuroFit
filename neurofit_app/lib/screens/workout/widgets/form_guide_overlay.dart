import 'package:flutter/material.dart';
import '../../../models/exercise.dart';
import '../../../services/mediapipe_service.dart';
import '../exercise_preview_screen.dart';
import '../guidance_video_screen.dart';

class FormGuideOverlay extends StatelessWidget {
  final Exercise exercise;
  final FormCorrection? correction;

  const FormGuideOverlay({
    super.key,
    required this.exercise,
    this.correction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                'Form Guide',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...exercise.formTips.map((tip) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('\u2022 ',
                        style: TextStyle(color: Colors.white70)),
                    Expanded(
                      child: Text(
                        tip,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              )),
          if (ExercisePreviewScreen.folders.containsKey(exercise.id)) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Preview · How to perform'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ExercisePreviewScreen(
                  exerciseName: exercise.name,
                  assetFolder: ExercisePreviewScreen.folders[exercise.id]!,
                ),
              )),
            ),
          ],
          TextButton.icon(
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Images & exercise steps'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => GuidanceVideoScreen(
                exerciseName: exercise.name,
                fallbackExercise: exercise,
              ),
            )),
          ),
          if (correction != null) ...[
            const Divider(color: Colors.white24),
            Row(
              children: [
                Icon(
                  correction!.severity == 'critical'
                      ? Icons.warning
                      : Icons.info,
                  color: correction!.severity == 'critical'
                      ? Colors.orange
                      : Colors.yellow,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    correction!.correction,
                    style: TextStyle(
                      color: correction!.severity == 'critical'
                          ? Colors.orange
                          : Colors.yellow,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
