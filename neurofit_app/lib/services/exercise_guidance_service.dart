import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/exercise.dart';
import 'pose_analysis.dart';
import '../training/training_store.dart';

class ExerciseGuidance {
  const ExerciseGuidance({
    required this.id,
    required this.name,
    required this.steps,
    required this.primaryMuscle,
    required this.secondaryMuscles,
    required this.equipment,
    required this.imageFolder,
  });

  final String id;
  final String name;
  final List<String> steps;
  final String primaryMuscle;
  final List<String> secondaryMuscles;
  final String equipment;
  final String? imageFolder;

  factory ExerciseGuidance.fromCatalogRecord(
    Map<String, dynamic> record, {
    String? imageFolder,
  }) {
    final steps = _englishSteps(record['instruction_steps']) ??
        _englishSteps(record['instructions']) ??
        const <String>[];
    final primaryMuscles = _strings(record['primaryMuscles']);
    final primary = _text(record['target']).isNotEmpty
        ? _text(record['target'])
        : primaryMuscles.isNotEmpty
            ? primaryMuscles.first
            : _text(record['muscle_group']);
    return ExerciseGuidance(
      id: _text(record['id']),
      name: _text(record['name']),
      steps: List.unmodifiable(steps),
      primaryMuscle: primary,
      secondaryMuscles: List.unmodifiable(
        _strings(record['secondary_muscles'] ?? record['secondaryMuscles']),
      ),
      equipment: _text(record['equipment']),
      imageFolder: imageFolder,
    );
  }

  factory ExerciseGuidance.fromWorkoutExercise(Exercise exercise) =>
      ExerciseGuidance(
        id: exercise.id,
        name: exercise.name,
        steps: List.unmodifiable(
          exercise.formTips.isNotEmpty
              ? exercise.formTips
              : exercise.description.trim().isEmpty
                  ? const <String>[]
                  : [exercise.description.trim()],
        ),
        primaryMuscle: exercise.muscleGroup,
        secondaryMuscles: const [],
        equipment: '',
        imageFolder: ExerciseImageResolver.candidateFolder(exercise.name),
      );

  static List<String>? _englishSteps(Object? source) {
    final Object? english = source is Map ? source['en'] : source;
    if (english is List) {
      final steps = english
          .whereType<String>()
          .map((step) => step.trim())
          .where((step) => step.isNotEmpty)
          .toList(growable: false);
      return steps.isEmpty ? null : steps;
    }
    if (english is String && english.trim().isNotEmpty) {
      return [english.trim()];
    }
    return null;
  }

  static List<String> _strings(Object? source) => source is List
      ? source
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false)
      : const [];

  static String _text(Object? value) => value?.toString().trim() ?? '';
}

abstract final class ExerciseImageResolver {
  static const cdnRoot =
      'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises';

  static Map<String, String>? _catalogImageFolders;

  static Future<Map<String, String>> loadCatalogImageFolders() async {
    final cached = _catalogImageFolders;
    if (cached != null) return cached;
    try {
      final json = await rootBundle
          .loadString('assets/data/exercise_guidance_images.json');
      final decoded = jsonDecode(json) as Map;
      final folders = <String, String>{};
      for (final entry in decoded.entries) {
        final folder = entry.value?.toString().trim() ?? '';
        if (folder.isNotEmpty) folders[entry.key.toString()] = folder;
      }
      return _catalogImageFolders = Map.unmodifiable(folders);
    } catch (_) {
      return const {};
    }
  }

  static String folderForRecord(
    Map<String, dynamic> record, {
    required Map<String, String> catalogFolders,
  }) {
    final id = record['id']?.toString().trim() ?? '';
    final mapped = catalogFolders[id];
    if (mapped != null) return mapped;

    final images = record['images'];
    if (images is List && images.isNotEmpty && images.first is String) {
      final relativePath = images.first as String;
      final slash = relativePath.indexOf('/');
      if (slash > 0) return relativePath.substring(0, slash);
    }
    return candidateFolder(record['name']?.toString() ?? '');
  }

  /// Generates the source repository's folder convention for catalog entries
  /// without a verified name match. A nonexistent path is handled by the
  /// viewer's image error fallback.
  static String candidateFolder(String exerciseName) {
    final cleaned = exerciseName
        .trim()
        .replaceAll('/', '_')
        .replaceAll(RegExp("['’]"), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (cleaned.isEmpty) return '';
    return cleaned
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => part
            .split('-')
            .map((segment) => segment.isEmpty
                ? segment
                : '${segment[0].toUpperCase()}${segment.substring(1).toLowerCase()}')
            .join('-'))
        .join('_');
  }

  static String? imageUrl(String? folder, int position) {
    if (folder == null || folder.isEmpty || (position != 0 && position != 1)) {
      return null;
    }
    return '$cdnRoot/$folder/$position.jpg';
  }
}

abstract final class ExerciseGuidanceService {
  static String normalizeName(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  static Uri youtubeSearchUri(String exerciseName) => Uri.https(
        'www.youtube.com',
        '/results',
        {'search_query': '$exerciseName proper form tutorial'},
      );

  static Future<ExerciseGuidance> load(
    String exerciseName, {
    Exercise? fallbackExercise,
  }) async {
    final records = await TrainingStore.loadExerciseCatalog();
    ExerciseFormRuleRegistry.registerReferenceCatalog(records);
    final wanted = normalizeName(exerciseName);
    Map<String, dynamic>? record;
    for (final candidate in records) {
      if (normalizeName('${candidate['name'] ?? ''}') == wanted) {
        record = candidate;
        break;
      }
    }

    if (record == null) {
      if (fallbackExercise != null) {
        return ExerciseGuidance.fromWorkoutExercise(fallbackExercise);
      }
      return ExerciseGuidance(
        id: '',
        name: exerciseName,
        steps: const [],
        primaryMuscle: '',
        secondaryMuscles: const [],
        equipment: '',
        imageFolder: ExerciseImageResolver.candidateFolder(exerciseName),
      );
    }

    final imageFolders = await ExerciseImageResolver.loadCatalogImageFolders();
    return ExerciseGuidance.fromCatalogRecord(
      record,
      imageFolder: ExerciseImageResolver.folderForRecord(
        record,
        catalogFolders: imageFolders,
      ),
    );
  }
}
