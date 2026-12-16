/// Architecture/reference note:
/// NeuroFit does not bundle native source files, models, or CSV/KNN pose data
/// from Google's [ML Kit Vision Quickstart](https://github.com/googlesamples/mlkit/tree/master/android/vision-quickstart).
/// The sample informed the live stream-tracking approach and patterns for
/// landmark in-frame confidence gating, normalized z-depth, and repetition
/// counter hysteresis. NeuroFit implements its evaluation rules in Dart using
/// landmarks supplied by the `google_mlkit_pose_detection` Flutter plugin.
import 'dart:math';

import '../models/exercise.dart';
import 'workout_catalog_service.dart';

enum MovementArchetype {
  hingeSquat,
  upperPushPull,
  isometricHold,
  dynamicOscillation,
  guidanceOnly,
}

enum AnalysisSupportTier { fullLiveForm, tempoRepOnly, guidanceOnly }

enum RequiredCameraAngle { side, front, any }

enum CameraProfile { sideProfile, frontFacing, unknown }

/// Capability description for one unique exercise in the built-in plans.
/// An entry in this registry declares the honest support tier; it is not a
/// claim that a movement has been clinically or empirically validated.
class ExerciseFormRule {
  const ExerciseFormRule({
    required this.exerciseId,
    required this.exerciseName,
    required this.archetype,
    required this.supportTier,
    this.requiredCameraAngle = RequiredCameraAngle.any,
    this.cameraAngleCue = 'Keep your full body visible in the frame.',
    this.guidanceTips = const [],
  });

  final String exerciseId;
  final String exerciseName;
  final MovementArchetype archetype;
  final AnalysisSupportTier supportTier;
  final RequiredCameraAngle requiredCameraAngle;
  final String cameraAngleCue;
  final List<String> guidanceTips;
}

/// Classifies the actual plans shown by the six built-in workout categories
/// and the generated home/gym week. The bundled 1,324-entry reference catalog
/// is not included unless an exercise is used in a NeuroFit plan.
abstract final class ExerciseFormRuleRegistry {
  static List<Exercise> get builtInExercises {
    final unique = <String, Exercise>{};
    for (final category in WorkoutCatalogService.categories) {
      for (final plan in category.plans) {
        for (final exercise in [
          ...plan.exercises,
          for (final day in plan.programDays) ...day.exercises,
        ]) {
          unique.putIfAbsent(exercise.id, () => exercise);
        }
      }
    }
    for (final home in [true, false]) {
      for (final day in WorkoutCatalogService.generate7DayPlanCustom(
        profile: null,
        isHomeWorkout: home,
      )) {
        for (final exercise in day.plan?.exercises ?? const <Exercise>[]) {
          unique.putIfAbsent(exercise.id, () => exercise);
        }
      }
    }
    return unique.values.toList(growable: false);
  }

  static final Map<String, ExerciseFormRule> _candidateRulesById = {
    for (final exercise in builtInExercises) exercise.id: _classify(exercise),
  };

  /// The HUD selects by display name, while plans can contain duplicate names
  /// with differing apparatus/details. For those, expose the most conservative
  /// capability so one variant cannot accidentally inherit another's grading.
  static Map<String, ExerciseFormRule> _rulesByName =
      _buildNameRules(_candidateRulesById);
  static Map<String, ExerciseFormRule> get rulesByName => _rulesByName;

  /// IDs retain their distinct catalog entries, but receive the same safe
  /// capability as the display-name selection the HUD can actually make.
  static Map<String, ExerciseFormRule> _rulesById = {
    for (final entry in _candidateRulesById.entries)
      entry.key: _applyNameCapability(entry.value),
  };
  static Map<String, ExerciseFormRule> get rulesById => _rulesById;

  /// Adds the full exercise-reference asset used by the custom training flow.
  /// Plan entries remain included, and duplicate display names resolve to the
  /// most conservative support tier.
  static void registerReferenceCatalog(List<Map<String, dynamic>> records) {
    for (final record in records) {
      final id = '${record['id'] ?? ''}'.trim();
      final name = '${record['name'] ?? ''}'.trim();
      if (id.isEmpty || name.isEmpty) continue;
      final equipment = '${record['equipment'] ?? ''}';
      _candidateRulesById.putIfAbsent(
        'reference:$id',
        () => _classifyFields(
          exerciseId: 'reference:$id',
          exerciseName: name,
          movementDetails: '$name $equipment',
          guidanceTips: _referenceTips(record['instructions']),
        ),
      );
    }
    _rulesByName = _buildNameRules(_candidateRulesById);
    _rulesById = {
      for (final entry in _candidateRulesById.entries)
        entry.key: _applyNameCapability(entry.value),
    };
  }

  static List<String> _referenceTips(dynamic rawInstructions) {
    final english = rawInstructions is Map ? rawInstructions['en'] : null;
    if (english is String) {
      return english
          .split(RegExp(r'(?<=[.!?])\s+'))
          .map((tip) => tip.trim())
          .where((tip) => tip.isNotEmpty)
          .take(3)
          .toList(growable: false);
    }
    if (english is List) {
      return english
          .whereType<String>()
          .map((tip) => tip.trim())
          .where((tip) => tip.isNotEmpty)
          .take(3)
          .toList(growable: false);
    }
    return const [];
  }

  static Map<String, ExerciseFormRule> _buildNameRules(
      Map<String, ExerciseFormRule> source) {
    final grouped = <String, List<ExerciseFormRule>>{};
    for (final rule in source.values) {
      grouped.putIfAbsent(_normalize(rule.exerciseName), () => []).add(rule);
    }
    return {
      for (final entry in grouped.entries)
        entry.key: entry.value.reduce((a, b) =>
            _tierRank(a.supportTier) >= _tierRank(b.supportTier) ? a : b),
    };
  }

  static ExerciseFormRule _applyNameCapability(ExerciseFormRule rule) {
    final safeRule = _rulesByName[_normalize(rule.exerciseName)]!;
    return ExerciseFormRule(
      exerciseId: rule.exerciseId,
      exerciseName: rule.exerciseName,
      archetype: safeRule.archetype,
      supportTier: safeRule.supportTier,
      requiredCameraAngle: safeRule.requiredCameraAngle,
      cameraAngleCue: safeRule.cameraAngleCue,
      guidanceTips: safeRule.guidanceTips,
    );
  }

  static int _tierRank(AnalysisSupportTier tier) => switch (tier) {
        AnalysisSupportTier.fullLiveForm => 0,
        AnalysisSupportTier.tempoRepOnly => 1,
        AnalysisSupportTier.guidanceOnly => 2,
      };

  static ExerciseFormRule? forName(String name) {
    final key = _normalize(name);
    final direct = _rulesByName[key];
    if (direct != null) return direct;
    const aliases = {
      'squat': 'bodyweight squats',
      'push up': 'pushups',
      'plank': 'plank hold',
      'lunge': 'forward lunges',
    };
    final alias = aliases[key];
    return alias == null ? null : _rulesByName[alias];
  }

  static ExerciseFormRule _classify(Exercise exercise) {
    return _classifyFields(
      exerciseId: exercise.id,
      exerciseName: exercise.name,
      movementDetails: '${exercise.name} ${exercise.description}',
      guidanceTips: exercise.formTips,
    );
  }

  static ExerciseFormRule _classifyFields({
    required String exerciseId,
    required String exerciseName,
    required String movementDetails,
    required List<String> guidanceTips,
  }) {
    final name = _normalize(exerciseName);
    final normalizedDetails = _normalize('$exerciseName $movementDetails');
    // Apparatus and body-position variants can hide key joints or materially
    // change the movement. Keep them in guidance mode until they have their
    // own validated rule rather than inheriting a superficially similar one.
    final jumpingJacks = name.contains('jumping jack');
    final obscuredOrUnsupported = [
      'bench',
      'cable',
      'machine',
      'seated',
      'lying',
      'decline',
      'pullover',
      'pulldown',
      'dip',
      'superman',
      'bicycle crunch',
      'burpee',
      'jump',
      'pulse',
      'renegade',
      'superset',
      'plank drag',
      'plank jack',
      'shoulder tap',
      'knee tap',
      'hip dip',
      '21s',
      'pike',
      'balance',
    ].any((token) =>
        normalizedDetails.contains(token) &&
        !(token == 'jump' && jumpingJacks));
    final liveRule = !obscuredOrUnsupported &&
        (name.contains('squat') ||
            name.contains('pushup') ||
            name.contains('push up') ||
            name.contains('plank') ||
            name.contains('lunge') ||
            name.contains('split squat') ||
            name.contains('step up') ||
            name.contains('glute bridge') ||
            name.contains('hip thrust') ||
            name.contains('romanian deadlift') ||
            name.contains('deadlift') ||
            name.contains('hip hinge') ||
            name.contains('curl') ||
            name.contains('bent over row') ||
            name.contains('wall sit'));
    final tempoTokens = [
      'jumping jack',
      'mountain climber',
      'high knee',
      'calf raise',
      'knee raise',
    ];
    final tempoRule = !obscuredOrUnsupported && tempoTokens.any(name.contains);
    if (liveRule || tempoRule) {
      final archetype = name.contains('plank') || name.contains('wall sit')
          ? MovementArchetype.isometricHold
          : tempoRule
              ? MovementArchetype.dynamicOscillation
              : name.contains('push') ||
                      name.contains('curl') ||
                      name.contains('row')
                  ? MovementArchetype.upperPushPull
                  : MovementArchetype.hingeSquat;
      return ExerciseFormRule(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        archetype: archetype,
        supportTier: liveRule
            ? AnalysisSupportTier.fullLiveForm
            : AnalysisSupportTier.tempoRepOnly,
        requiredCameraAngle: tempoRule
            ? RequiredCameraAngle.front
            : name.contains('push')
                ? RequiredCameraAngle.front
                : name.contains('plank') ||
                        name.contains('wall sit') ||
                        name.contains('deadlift') ||
                        name.contains('hinge') ||
                        name.contains('curl') ||
                        name.contains('row')
                    ? RequiredCameraAngle.side
                    : RequiredCameraAngle.any,
        cameraAngleCue: tempoRule
            ? 'Use a front view and keep your hips, knees and ankles visible.'
            : 'Use a side view; keep the joints for this movement visible.',
        guidanceTips: guidanceTips,
      );
    }

    // These movements have recognizable gross landmark cycles, but currently
    // lack enough exercise-specific form rules for live grading.
    return ExerciseFormRule(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      archetype: MovementArchetype.guidanceOnly,
      supportTier: AnalysisSupportTier.guidanceOnly,
      cameraAngleCue:
          'Use the exercise guide; this movement is not graded by the camera.',
      guidanceTips: guidanceTips,
    );
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// A single normalized pose keypoint (0..1 in image space) with a visibility
/// likelihood supplied by the on-device pose model.
class PoseLandmark {
  final double x;
  final double y;
  final double z;
  final double visibility;

  const PoseLandmark({
    required this.x,
    required this.y,
    required this.z,
    required this.visibility,
  });
}

/// Converts ML Kit's pixel coordinates into normalized 0..1 coordinates.
///
/// ML Kit always returns points in the upright frame described by the rotation
/// passed to [InputImage]. A 90 or 270 degree rotation swaps the axes, so the
/// raw camera width and height have to be swapped too; dividing by the raw
/// dimensions squashes the pose and corrupts every joint angle and overlay
/// position in portrait (the common case on a phone).
abstract final class PoseFrameGeometry {
  static bool swapsAxes(int rotationDegrees) => rotationDegrees % 180 != 0;

  static ({double x, double y}) normalize({
    required double x,
    required double y,
    required int imageWidth,
    required int imageHeight,
    required int rotationDegrees,
  }) {
    final swap = swapsAxes(rotationDegrees);
    final width = swap ? imageHeight : imageWidth;
    final height = swap ? imageWidth : imageHeight;
    return (
      x: (x / width).clamp(0.0, 1.0),
      y: (y / height).clamp(0.0, 1.0),
    );
  }
}

class FormCorrection {
  final String exerciseName;
  final String issue;
  final String correction;
  final String? videoTutorialId;
  final String severity;

  const FormCorrection({
    required this.exerciseName,
    required this.issue,
    required this.correction,
    this.videoTutorialId,
    required this.severity,
  });
}

/// Exponential moving average for per-frame landmark noise. Missing or weak
/// detections are never blended into the previous pose.
class LandmarkSmoother {
  LandmarkSmoother({this.alpha = 0.4}) : assert(alpha > 0 && alpha <= 1);
  final double alpha;
  List<PoseLandmark>? _previous;

  List<PoseLandmark> smooth(List<PoseLandmark> current) {
    final previous = _previous;
    if (previous == null || previous.length != current.length) {
      _previous = List.unmodifiable(current);
      return current;
    }
    final output = List<PoseLandmark>.generate(current.length, (index) {
      final now = current[index];
      final before = previous[index];
      if (now.visibility < 0.65) return now;
      final a = alpha;
      return PoseLandmark(
        x: before.x + a * (now.x - before.x),
        y: before.y + a * (now.y - before.y),
        z: before.z + a * (now.z - before.z),
        visibility: now.visibility,
      );
    });
    _previous = List.unmodifiable(output);
    return output;
  }

  void reset() => _previous = null;
}

/// Accumulates hold time only while form remains valid. A broken frame pauses
/// the clock; a later valid frame resumes without crediting the gap.
class HoldTracker {
  Duration elapsed = Duration.zero;
  DateTime? _lastValidFrame;

  Duration update({required bool aligned, required DateTime at}) {
    if (!aligned) {
      _lastValidFrame = null;
      return elapsed;
    }
    final previous = _lastValidFrame;
    if (previous != null && at.isAfter(previous)) {
      final delta = at.difference(previous);
      elapsed += delta > const Duration(milliseconds: 500)
          ? const Duration(milliseconds: 500)
          : delta;
    }
    _lastValidFrame = at;
    return elapsed;
  }

  void reset() {
    elapsed = Duration.zero;
    _lastValidFrame = null;
  }
}

/// Pure, platform-free pose maths and form rules.
///
/// Kept separate from [MediaPipeService] so the geometry and exercise rules can
/// be unit tested without a camera, a platform channel, or ML Kit.
///
/// The rules are deliberately described as 2D proxies. A single camera cannot
/// measure frontal-plane valgus or sagittal squat depth with clinical accuracy,
/// so each rule states the view and the signal it actually uses.
abstract final class PoseAnalyzer {
  /// Minimum per-landmark visibility before a joint is trusted.
  static const double minimumVisibility = 0.35;

  /// Index landmarks follow the MediaPipe/BlazePose 33-point ordering.
  static const int leftShoulder = 11;
  static const int rightShoulder = 12;
  static const int leftElbow = 13;
  static const int rightElbow = 14;
  static const int leftWrist = 15;
  static const int rightWrist = 16;
  static const int leftHip = 23;
  static const int rightHip = 24;
  static const int leftKnee = 25;
  static const int rightKnee = 26;
  static const int leftAnkle = 27;
  static const int rightAnkle = 28;

  /// Valgus proxy: knees narrower than the ankles by more than 15%.
  static const double kneeValgusRatio = 0.85;
  static const double minimumStanceWidth = 0.08;

  /// Depth proxy: from a side view, the knee must be flexed and the hip angle
  /// must close to roughly 100 degrees (Table 33), with a 15 degree tolerance.
  static const double squatDepthKneeFlexion = 140;
  static const double squatDepthHipAngle = 115;

  /// Frontal-plane push-up proxy: angle between the torso and the upper arm.
  static const double pushUpAbductionAngle = 75;

  /// Plank thresholds from Table 33: sag is more than 15 degrees off straight;
  /// a hip angle below 155 degrees is a pike.
  static const double plankSagDeviation = 15;
  static const double plankPikeAngle = 155;

  /// Angle at [b] in degrees for the polyline a-b-c. Returns 0 for degenerate
  /// input (coincident points) instead of NaN.
  static double jointAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final v1x = a.x - b.x;
    final v1y = a.y - b.y;
    final v2x = c.x - b.x;
    final v2y = c.y - b.y;
    final mag1 = sqrt(v1x * v1x + v1y * v1y);
    final mag2 = sqrt(v2x * v2x + v2y * v2y);
    if (mag1 == 0 || mag2 == 0) return 0;
    final cosAngle = ((v1x * v2x + v1y * v2y) / (mag1 * mag2)).clamp(-1.0, 1.0);
    return acos(cosAngle) * 180 / pi;
  }

  /// Three-dimensional angle using the pose model's normalized z coordinate.
  static double jointAngle3d(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final ax = a.x - b.x;
    final ay = a.y - b.y;
    final az = a.z - b.z;
    final cx = c.x - b.x;
    final cy = c.y - b.y;
    final cz = c.z - b.z;
    final first = sqrt(ax * ax + ay * ay + az * az);
    final second = sqrt(cx * cx + cy * cy + cz * cz);
    if (first == 0 || second == 0) return 0;
    final cosine =
        ((ax * cx + ay * cy + az * cz) / (first * second)).clamp(-1.0, 1.0);
    return acos(cosine) * 180 / pi;
  }

  static double torsoInclination(PoseLandmark shoulder, PoseLandmark hip) =>
      atan2((shoulder.x - hip.x).abs(), (shoulder.y - hip.y).abs()) * 180 / pi;

  /// Estimate view from shoulder and hip width in image space and depth. This
  /// is a coarse warning signal, not a calibrated camera-pose classifier.
  static CameraProfile cameraProfile(List<PoseLandmark> landmarks) {
    if (!areVisible(
        landmarks, const [leftShoulder, rightShoulder, leftHip, rightHip],
        minVisibility: 0.65)) return CameraProfile.unknown;
    final shoulderWidth =
        (landmarks[leftShoulder].x - landmarks[rightShoulder].x).abs();
    final hipWidth = (landmarks[leftHip].x - landmarks[rightHip].x).abs();
    final depthSpread =
        ((landmarks[leftShoulder].z - landmarks[rightShoulder].z).abs() +
                (landmarks[leftHip].z - landmarks[rightHip].z).abs()) /
            2;
    if (shoulderWidth < 0.10 && hipWidth < 0.10 && depthSpread > 0.03) {
      return CameraProfile.sideProfile;
    }
    if (shoulderWidth >= 0.10 && hipWidth >= 0.10) {
      return CameraProfile.frontFacing;
    }
    return CameraProfile.unknown;
  }

  static bool isVisible(
    List<PoseLandmark> landmarks,
    int index, {
    double minVisibility = minimumVisibility,
  }) =>
      index >= 0 &&
      index < landmarks.length &&
      landmarks[index].visibility >= minVisibility;

  static bool areVisible(
    List<PoseLandmark> landmarks,
    List<int> indices, {
    double minVisibility = minimumVisibility,
  }) =>
      indices.every(
          (index) => isVisible(landmarks, index, minVisibility: minVisibility));

  /// Horizontal mapping for the skeleton overlay. Front-camera previews are
  /// mirrored by the platform, so the overlay has to mirror the landmarks too.
  static double previewX(double x, {required bool mirror}) =>
      mirror ? 1 - x : x;

  /// Returns null only when there is no pose at all. A pose that is present but
  /// missing the joints a rule needs returns a `Camera framing` info message so
  /// the athlete is told how to reposition instead of the coach going silent.
  static FormCorrection? evaluateForm(
      String exerciseName, List<PoseLandmark> landmarks) {
    if (landmarks.isEmpty) return null;
    final name = exerciseName
        .toLowerCase()
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    final registeredRule = ExerciseFormRuleRegistry.forName(exerciseName);
    if (registeredRule?.supportTier == AnalysisSupportTier.guidanceOnly) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Exercise not analyzed',
        correction:
            'Live form checks are not available for this exercise. Use the exercise guide and form tips.',
        severity: 'info',
      );
    }
    if (name.contains('squat')) return _evaluateSquat(exerciseName, landmarks);
    if (name.contains('push')) return _evaluatePushUp(exerciseName, landmarks);
    if (name.contains('plank')) return _evaluatePlank(exerciseName, landmarks);
    if (name.contains('wall sit')) {
      return _evaluateWallSit(exerciseName, landmarks);
    }
    if (name.contains('lunge') ||
        name.contains('split squat') ||
        name.contains('step up')) {
      return _evaluateLunge(exerciseName, landmarks);
    }
    if (name.contains('glute bridge') || name.contains('hip thrust')) {
      return _evaluateBridge(exerciseName, landmarks);
    }
    if (name.contains('romanian deadlift') ||
        name.contains('deadlift') ||
        name.contains('hip hinge')) {
      return _evaluateHipHinge(exerciseName, landmarks);
    }
    if (name.contains('bent over row')) {
      return _evaluateBentOverRow(exerciseName, landmarks);
    }
    if (name.contains('curl') ||
        name.contains('bicep') ||
        name.contains('tricep extension')) {
      return _evaluateCurl(exerciseName, landmarks);
    }
    return FormCorrection(
      exerciseName: exerciseName,
      issue: 'Exercise not analyzed',
      correction:
          'Live form checks are not available for this exercise yet. Use the exercise guide and form tips.',
      severity: 'info',
    );
  }

  static FormCorrection _evaluateSquat(
      String exerciseName, List<PoseLandmark> landmarks) {
    final valgusVisible = areVisible(landmarks, const [
      leftHip,
      rightHip,
      leftKnee,
      rightKnee,
      leftAnkle,
      rightAnkle,
    ]);
    final leftDepth = areVisible(
        landmarks, const [leftShoulder, leftHip, leftKnee, leftAnkle]);
    final rightDepth = areVisible(
        landmarks, const [rightShoulder, rightHip, rightKnee, rightAnkle]);

    if (!valgusVisible && !leftDepth && !rightDepth) {
      return _framing(exerciseName, 'hips, knees and ankles');
    }

    if (valgusVisible && _kneeValgus(landmarks)) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Knees caving inward',
        correction: 'Push your knees out so they track over your toes.',
        severity: 'warning',
      );
    }

    if (leftDepth || rightDepth) {
      final side = leftDepth ? _leftLeg : _rightLeg;
      final knee = jointAngle(
          landmarks[side.hip], landmarks[side.knee], landmarks[side.ankle]);
      final hip = jointAngle(
          landmarks[side.shoulder], landmarks[side.hip], landmarks[side.knee]);
      if (knee < squatDepthKneeFlexion && hip > squatDepthHipAngle) {
        return FormCorrection(
          exerciseName: exerciseName,
          issue: 'Squat depth',
          correction:
              'Lower your hips until your thighs are parallel to the floor.',
          severity: 'warning',
        );
      }
    }
    return _goodForm(exerciseName);
  }

  /// Frontal-plane proxy: knees that converge inside the ankle line, or a knee
  /// that sits medial to its own hip-ankle line, indicate inward collapse.
  static bool _kneeValgus(List<PoseLandmark> landmarks) {
    final ankleGap = (landmarks[leftAnkle].x - landmarks[rightAnkle].x).abs();
    if (ankleGap < minimumStanceWidth) return false;
    final kneeGap = (landmarks[leftKnee].x - landmarks[rightKnee].x).abs();
    if (kneeGap < ankleGap * kneeValgusRatio) return true;

    // The per-leg offset is only meaningful from the front, where the hips are
    // horizontally separated. In a side view the hips overlap and the knee's
    // forward position would look like a medial offset.
    final hipGap = (landmarks[leftHip].x - landmarks[rightHip].x).abs();
    if (hipGap < 0.08) return false;
    return _medialOffset(landmarks, leftHip, leftKnee, leftAnkle) > 0.035 ||
        _medialOffset(landmarks, rightHip, rightKnee, rightAnkle) > 0.035;
  }

  /// Positive when the knee is closer to the body centre than the hip-ankle
  /// line at the knee's height, for a front-facing pose.
  static double _medialOffset(
      List<PoseLandmark> landmarks, int hip, int knee, int ankle) {
    final h = landmarks[hip];
    final k = landmarks[knee];
    final a = landmarks[ankle];
    final dy = a.y - h.y;
    if (dy.abs() < 1e-6) return 0;
    final t = ((k.y - h.y) / dy).clamp(0.0, 1.0);
    final lineX = h.x + (a.x - h.x) * t;
    final centreX = (landmarks[leftHip].x + landmarks[rightHip].x) / 2;
    final side = h.x <= centreX ? 1.0 : -1.0;
    return (k.x - lineX) * side;
  }

  static FormCorrection _evaluatePushUp(
      String exerciseName, List<PoseLandmark> landmarks) {
    final left =
        areVisible(landmarks, const [leftShoulder, leftHip, leftElbow]);
    final right =
        areVisible(landmarks, const [rightShoulder, rightHip, rightElbow]);
    if (!left && !right) {
      return _framing(exerciseName, 'shoulders, hips and elbows');
    }
    final shoulder = left ? leftShoulder : rightShoulder;
    final hip = left ? leftHip : rightHip;
    final elbow = left ? leftElbow : rightElbow;
    // Flare is a frontal-plane signal. In a side view the torso is horizontal
    // and the upper arm points down, which would look like a flare even when
    // the elbows are tucked.
    final frontView = (landmarks[hip].x - landmarks[shoulder].x).abs() < 0.08;
    final abduction =
        jointAngle(landmarks[hip], landmarks[shoulder], landmarks[elbow]);
    if (frontView && abduction > pushUpAbductionAngle) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Elbows flaring',
        correction: 'Tuck your elbows to about 45 degrees from your torso.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluatePlank(
      String exerciseName, List<PoseLandmark> landmarks) {
    final left =
        areVisible(landmarks, const [leftShoulder, leftHip, leftAnkle]);
    final right =
        areVisible(landmarks, const [rightShoulder, rightHip, rightAnkle]);
    if (!left && !right) {
      return _framing(exerciseName, 'shoulders, hips and ankles');
    }
    final shoulder = left ? leftShoulder : rightShoulder;
    final hip = left ? leftHip : rightHip;
    final ankle = left ? leftAnkle : rightAnkle;
    final angle =
        jointAngle(landmarks[shoulder], landmarks[hip], landmarks[ankle]);
    final deviation = (180 - angle).abs();
    if (deviation <= plankSagDeviation) return _goodForm(exerciseName);

    final s = landmarks[shoulder];
    final h = landmarks[hip];
    final a = landmarks[ankle];
    final dx = a.x - s.x;
    final t = dx.abs() < 1e-6 ? 0.5 : ((h.x - s.x) / dx).clamp(0.0, 1.0);
    final lineY = s.y + (a.y - s.y) * t;
    final hipBelowLine = h.y > lineY;

    if (hipBelowLine) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Hips sagging',
        correction: 'Engage your core and glutes to lift your hips.',
        severity: 'warning',
      );
    }
    if (angle < plankPikeAngle || !hipBelowLine) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Hips piking',
        correction: 'Lower your hips until your body forms a straight line.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateWallSit(
      String exerciseName, List<PoseLandmark> landmarks) {
    final side = areVisible(landmarks, const [leftHip, leftKnee, leftAnkle])
        ? _leftLeg
        : areVisible(landmarks, const [rightHip, rightKnee, rightAnkle])
            ? _rightLeg
            : null;
    if (side == null) return _framing(exerciseName, 'hips, knees and ankles');
    final knee = jointAngle(
        landmarks[side.hip], landmarks[side.knee], landmarks[side.ankle]);
    if (knee > 110) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Wall sit depth',
        correction:
            'Lower into the hold until your knees are near a right angle.',
        severity: 'warning',
      );
    }
    if (knee < 75) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Wall sit depth',
        correction: 'Raise slightly to avoid an excessively deep knee bend.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateLunge(
      String exerciseName, List<PoseLandmark> landmarks) {
    final left = areVisible(landmarks, const [leftHip, leftKnee, leftAnkle]);
    final right =
        areVisible(landmarks, const [rightHip, rightKnee, rightAnkle]);
    if (!left && !right) {
      return _framing(exerciseName, 'hips, knees and ankles');
    }
    final side = left ? _leftLeg : _rightLeg;
    final knee = jointAngle(
        landmarks[side.hip], landmarks[side.knee], landmarks[side.ankle]);
    if (knee < 70) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Lunge depth',
        correction: 'Keep the front knee bent to about 90 degrees.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateBridge(
      String exerciseName, List<PoseLandmark> landmarks) {
    final left = areVisible(landmarks, const [leftShoulder, leftHip, leftKnee]);
    final right =
        areVisible(landmarks, const [rightShoulder, rightHip, rightKnee]);
    if (!left && !right)
      return _framing(exerciseName, 'shoulders, hips and knees');
    final shoulder = left ? leftShoulder : rightShoulder;
    final hip = left ? leftHip : rightHip;
    final knee = left ? leftKnee : rightKnee;
    final angle =
        jointAngle(landmarks[shoulder], landmarks[hip], landmarks[knee]);
    if (angle < 145) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Hip extension',
        correction:
            'Lift your hips until your shoulders, hips and knees align.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateHipHinge(
      String exerciseName, List<PoseLandmark> landmarks) {
    final side = areVisible(landmarks, const [leftShoulder, leftHip, leftKnee])
        ? _leftLeg
        : areVisible(landmarks, const [rightShoulder, rightHip, rightKnee])
            ? _rightLeg
            : null;
    if (side == null)
      return _framing(exerciseName, 'shoulders, hips and knees');
    final torsoAngle =
        torsoInclination(landmarks[side.shoulder], landmarks[side.hip]);
    if (torsoAngle > 75) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Torso inclination',
        correction: 'Reduce the forward lean and keep your back controlled.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateBentOverRow(
      String exerciseName, List<PoseLandmark> landmarks) {
    final side = areVisible(landmarks, const [leftShoulder, leftHip])
        ? _leftLeg
        : areVisible(landmarks, const [rightShoulder, rightHip])
            ? _rightLeg
            : null;
    if (side == null ||
        !areVisible(landmarks, [side.shoulder, side.hip, side.knee])) {
      return _framing(exerciseName, 'shoulders, hips and knees');
    }
    final inclination =
        torsoInclination(landmarks[side.shoulder], landmarks[side.hip]);
    if (inclination < 15 || inclination > 60) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Row torso position',
        correction:
            'Hinge at your hips and keep your back controlled during the row.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateCurl(
      String exerciseName, List<PoseLandmark> landmarks) {
    final side = _visibleArm(landmarks);
    if (side == null)
      return _framing(exerciseName, 'shoulders, elbows and wrists');
    final shoulder = side.shoulder;
    final elbow = side.elbow;
    final upperArmDx = (landmarks[elbow].x - landmarks[shoulder].x).abs();
    final upperArmDy = (landmarks[elbow].y - landmarks[shoulder].y).abs();
    if (upperArmDx > upperArmDy * 0.8) {
      return FormCorrection(
        exerciseName: exerciseName,
        issue: 'Elbow drifting',
        correction: 'Keep your upper arm steady beside your torso.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static ({int shoulder, int elbow, int wrist})? _visibleArm(
      List<PoseLandmark> landmarks) {
    if (areVisible(landmarks, const [leftShoulder, leftElbow, leftWrist])) {
      return (shoulder: leftShoulder, elbow: leftElbow, wrist: leftWrist);
    }
    if (areVisible(landmarks, const [rightShoulder, rightElbow, rightWrist])) {
      return (shoulder: rightShoulder, elbow: rightElbow, wrist: rightWrist);
    }
    return null;
  }

  static const ({int shoulder, int hip, int knee, int ankle}) _leftLeg = (
    shoulder: leftShoulder,
    hip: leftHip,
    knee: leftKnee,
    ankle: leftAnkle,
  );

  static const ({int shoulder, int hip, int knee, int ankle}) _rightLeg = (
    shoulder: rightShoulder,
    hip: rightHip,
    knee: rightKnee,
    ankle: rightAnkle,
  );

  static FormCorrection _framing(String exerciseName, String bodyParts) =>
      FormCorrection(
        exerciseName: exerciseName,
        issue: 'Camera framing',
        correction: 'Step back so your $bodyParts stay in the frame.',
        severity: 'info',
      );

  static FormCorrection _goodForm(String exerciseName) => FormCorrection(
        exerciseName: exerciseName,
        issue: 'Form looks good',
        correction: 'Key joints are visible. Keep the movement controlled.',
        severity: 'info',
      );
}

/// Counts repetitions from the same visible side of the body.
///
/// Squats count from hip-knee-ankle flexion and push-ups from
/// shoulder-elbow-wrist flexion. A rep is counted only after the joint has
/// passed through a clear down phase, which avoids double counts from jitter.
class RepCounter {
  int count = 0;
  bool _down = false;
  bool _dynamicArmsOpen = false;
  bool _dynamicKneeRaised = false;
  bool _calfRaised = false;
  double? _calfRestY;

  bool update(String exerciseName, List<PoseLandmark> landmarks) {
    final name = exerciseName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    if (_requiresHighConfidence(name) &&
        !PoseAnalyzer.areVisible(landmarks, _requiredFor(name),
            minVisibility: 0.65)) {
      _down = false;
      _dynamicArmsOpen = false;
      _dynamicKneeRaised = false;
      return false;
    }
    if (name.contains('jumping jack')) {
      final shoulderSpan = (landmarks[PoseAnalyzer.leftShoulder].x -
              landmarks[PoseAnalyzer.rightShoulder].x)
          .abs()
          .clamp(0.05, 1.0);
      final ankleSpan = (landmarks[PoseAnalyzer.leftAnkle].x -
              landmarks[PoseAnalyzer.rightAnkle].x)
          .abs();
      final handsAboveShoulders = landmarks[PoseAnalyzer.leftWrist].y <
              landmarks[PoseAnalyzer.leftShoulder].y &&
          landmarks[PoseAnalyzer.rightWrist].y <
              landmarks[PoseAnalyzer.rightShoulder].y;
      final open = handsAboveShoulders && ankleSpan > shoulderSpan * 1.6;
      if (open) _dynamicArmsOpen = true;
      if (_dynamicArmsOpen && !open) {
        _dynamicArmsOpen = false;
        count++;
        return true;
      }
      return false;
    }
    if (name.contains('calf raise')) {
      const required = [
        PoseAnalyzer.leftHip,
        PoseAnalyzer.rightHip,
        PoseAnalyzer.leftAnkle,
        PoseAnalyzer.rightAnkle,
      ];
      if (!PoseAnalyzer.areVisible(landmarks, required, minVisibility: 0.65)) {
        _calfRaised = false;
        _calfRestY = null;
        return false;
      }
      final hipY = (landmarks[PoseAnalyzer.leftHip].y +
              landmarks[PoseAnalyzer.rightHip].y) /
          2;
      final ankleY = (landmarks[PoseAnalyzer.leftAnkle].y +
              landmarks[PoseAnalyzer.rightAnkle].y) /
          2;
      final legScale = (ankleY - hipY).abs().clamp(0.2, 1.0);
      final restY = _calfRestY;
      if (restY == null) {
        _calfRestY = ankleY;
        return false;
      }
      final raised = (restY - ankleY) / legScale > 0.025;
      if (raised) _calfRaised = true;
      if (_calfRaised && !raised) {
        _calfRaised = false;
        _calfRestY = ankleY;
        count++;
        return true;
      }
      if (!raised) _calfRestY = ankleY;
      return false;
    }
    if (name.contains('mountain climber') ||
        name.contains('high knee') ||
        name.contains('knee raise')) {
      final leftRaised = landmarks[PoseAnalyzer.leftKnee].y <=
          landmarks[PoseAnalyzer.leftHip].y + 0.12;
      final rightRaised = landmarks[PoseAnalyzer.rightKnee].y <=
          landmarks[PoseAnalyzer.rightHip].y + 0.12;
      final raised = leftRaised || rightRaised;
      if (raised) _dynamicKneeRaised = true;
      if (_dynamicKneeRaised && !raised) {
        _dynamicKneeRaised = false;
        count++;
        return true;
      }
      return false;
    }
    if (name.contains('bent over row')) {
      final side = PoseAnalyzer._visibleArm(landmarks);
      if (side == null ||
          !PoseAnalyzer.areVisible(
              landmarks, [side.shoulder, side.elbow, side.wrist],
              minVisibility: 0.65)) {
        return false;
      }
      final angle = PoseAnalyzer.jointAngle(landmarks[side.shoulder],
          landmarks[side.elbow], landmarks[side.wrist]);
      return _updatePhase(angle, downBelow: 105, upAbove: 150);
    }
    if (name.contains('curl') || name.contains('bicep')) {
      final side = PoseAnalyzer._visibleArm(landmarks);
      if (side == null) return false;
      final angle = PoseAnalyzer.jointAngle(landmarks[side.shoulder],
          landmarks[side.elbow], landmarks[side.wrist]);
      return _updatePhase(angle, downBelow: 55, upAbove: 145);
    }
    if (name.contains('glute bridge') || name.contains('hip thrust')) {
      final side = _squatSide(landmarks);
      if (side == null) return false;
      final shoulder = side.hip == PoseAnalyzer.leftHip
          ? PoseAnalyzer.leftShoulder
          : PoseAnalyzer.rightShoulder;
      if (!PoseAnalyzer.areVisible(
          landmarks, [shoulder, side.hip, side.knee])) {
        return false;
      }
      final angle = PoseAnalyzer.jointAngle(
          landmarks[shoulder], landmarks[side.hip], landmarks[side.knee]);
      return _updatePhase(angle, downBelow: 140, upAbove: 165);
    }
    if (name.contains('deadlift') || name.contains('hip hinge')) {
      final side = _squatSide(landmarks);
      if (side == null) return false;
      final shoulder = side.hip == PoseAnalyzer.leftHip
          ? PoseAnalyzer.leftShoulder
          : PoseAnalyzer.rightShoulder;
      if (!PoseAnalyzer.areVisible(
          landmarks, [shoulder, side.hip, side.knee])) {
        return false;
      }
      final angle = PoseAnalyzer.jointAngle(
          landmarks[shoulder], landmarks[side.hip], landmarks[side.knee]);
      return _updatePhase(angle, downBelow: 145, upAbove: 165);
    }
    if (name.contains('lunge') || name.contains('step up')) {
      final side = _squatSide(landmarks);
      if (side == null) return false;
      final angle = PoseAnalyzer.jointAngle(
          landmarks[side.hip], landmarks[side.knee], landmarks[side.ankle]);
      return _updatePhase(angle, downBelow: 100, upAbove: 150);
    }
    if (name.contains('squat')) {
      final side = _squatSide(landmarks);
      if (side == null) return false;
      final angle = PoseAnalyzer.jointAngle(
          landmarks[side.hip], landmarks[side.knee], landmarks[side.ankle]);
      return _updatePhase(angle, downBelow: 105, upAbove: 155);
    }
    if (name.contains('push')) {
      final side = _pushSide(landmarks);
      if (side == null) return false;
      final angle = PoseAnalyzer.jointAngle(landmarks[side.shoulder],
          landmarks[side.elbow], landmarks[side.wrist]);
      return _updatePhase(angle, downBelow: 100, upAbove: 150);
    }
    return false;
  }

  static bool _requiresHighConfidence(String name) =>
      name.contains('jumping jack') ||
      name.contains('mountain climber') ||
      name.contains('high knee') ||
      name.contains('knee raise') ||
      name.contains('calf raise') ||
      name.contains('curl') ||
      name.contains('bicep') ||
      name.contains('glute bridge') ||
      name.contains('hip thrust') ||
      name.contains('deadlift') ||
      name.contains('hip hinge');

  static List<int> _requiredFor(String name) {
    if (name.contains('jumping jack')) {
      return const [
        PoseAnalyzer.leftShoulder,
        PoseAnalyzer.rightShoulder,
        PoseAnalyzer.leftWrist,
        PoseAnalyzer.rightWrist,
        PoseAnalyzer.leftAnkle,
        PoseAnalyzer.rightAnkle,
      ];
    }
    if (name.contains('calf raise')) {
      return const [
        PoseAnalyzer.leftHip,
        PoseAnalyzer.rightHip,
        PoseAnalyzer.leftAnkle,
        PoseAnalyzer.rightAnkle,
      ];
    }
    if (name.contains('curl') || name.contains('bicep')) {
      return const [
        PoseAnalyzer.leftShoulder,
        PoseAnalyzer.leftElbow,
        PoseAnalyzer.leftWrist,
        PoseAnalyzer.rightShoulder,
        PoseAnalyzer.rightElbow,
        PoseAnalyzer.rightWrist,
      ];
    }
    if (name.contains('glute bridge') || name.contains('hip thrust')) {
      return const [
        PoseAnalyzer.leftShoulder,
        PoseAnalyzer.leftHip,
        PoseAnalyzer.leftKnee,
        PoseAnalyzer.rightShoulder,
        PoseAnalyzer.rightHip,
        PoseAnalyzer.rightKnee,
      ];
    }
    if (name.contains('deadlift') || name.contains('hip hinge')) {
      return const [
        PoseAnalyzer.leftShoulder,
        PoseAnalyzer.leftHip,
        PoseAnalyzer.leftKnee,
        PoseAnalyzer.rightShoulder,
        PoseAnalyzer.rightHip,
        PoseAnalyzer.rightKnee,
      ];
    }
    return const [
      PoseAnalyzer.leftHip,
      PoseAnalyzer.rightHip,
      PoseAnalyzer.leftKnee,
      PoseAnalyzer.rightKnee,
    ];
  }

  void reset() {
    count = 0;
    _down = false;
    _dynamicArmsOpen = false;
    _dynamicKneeRaised = false;
    _calfRaised = false;
    _calfRestY = null;
  }

  bool _updatePhase(double angle,
      {required double downBelow, required double upAbove}) {
    if (angle < downBelow) _down = true;
    if (_down && angle > upAbove) {
      _down = false;
      count++;
      return true;
    }
    return false;
  }

  static ({int hip, int knee, int ankle})? _squatSide(
      List<PoseLandmark> landmarks) {
    if (PoseAnalyzer.areVisible(landmarks, const [
      PoseAnalyzer.leftHip,
      PoseAnalyzer.leftKnee,
      PoseAnalyzer.leftAnkle,
    ])) {
      return (
        hip: PoseAnalyzer.leftHip,
        knee: PoseAnalyzer.leftKnee,
        ankle: PoseAnalyzer.leftAnkle,
      );
    }
    if (PoseAnalyzer.areVisible(landmarks, const [
      PoseAnalyzer.rightHip,
      PoseAnalyzer.rightKnee,
      PoseAnalyzer.rightAnkle,
    ])) {
      return (
        hip: PoseAnalyzer.rightHip,
        knee: PoseAnalyzer.rightKnee,
        ankle: PoseAnalyzer.rightAnkle,
      );
    }
    return null;
  }

  static ({int shoulder, int elbow, int wrist})? _pushSide(
      List<PoseLandmark> landmarks) {
    if (PoseAnalyzer.areVisible(landmarks, const [
      PoseAnalyzer.leftShoulder,
      PoseAnalyzer.leftElbow,
      PoseAnalyzer.leftWrist,
    ])) {
      return (
        shoulder: PoseAnalyzer.leftShoulder,
        elbow: PoseAnalyzer.leftElbow,
        wrist: PoseAnalyzer.leftWrist,
      );
    }
    if (PoseAnalyzer.areVisible(landmarks, const [
      PoseAnalyzer.rightShoulder,
      PoseAnalyzer.rightElbow,
      PoseAnalyzer.rightWrist,
    ])) {
      return (
        shoulder: PoseAnalyzer.rightShoulder,
        elbow: PoseAnalyzer.rightElbow,
        wrist: PoseAnalyzer.rightWrist,
      );
    }
    return null;
  }
}

/// Small, testable frame gate used by the camera provider. Keeping it separate
/// from the provider makes the 10 FPS policy (report TC-08) verifiable.
class FrameThrottle {
  FrameThrottle({this.interval = const Duration(milliseconds: 100)});

  final Duration interval;
  DateTime? _last;

  bool allow(DateTime now) {
    final last = _last;
    if (last != null && now.difference(last) < interval) return false;
    _last = now;
    return true;
  }

  void reset() => _last = null;
}
