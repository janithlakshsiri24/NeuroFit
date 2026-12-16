import 'dart:math';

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
  static bool swapsAxes(int rotationDegrees) =>
      rotationDegrees % 180 != 0;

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
    final name = exerciseName.toLowerCase();
    if (name.contains('squat')) return _evaluateSquat(exerciseName, landmarks);
    if (name.contains('push')) return _evaluatePushUp(exerciseName, landmarks);
    if (name.contains('plank')) return _evaluatePlank(exerciseName, landmarks);
    if (name.contains('lunge')) return _evaluateLunge(exerciseName, landmarks);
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
    final leftDepth = areVisible(landmarks,
        const [leftShoulder, leftHip, leftKnee, leftAnkle]);
    final rightDepth = areVisible(landmarks,
        const [rightShoulder, rightHip, rightKnee, rightAnkle]);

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
      final knee = jointAngle(landmarks[side.hip],
          landmarks[side.knee], landmarks[side.ankle]);
      final hip = jointAngle(landmarks[side.shoulder],
          landmarks[side.hip], landmarks[side.knee]);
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
    final ankleGap =
        (landmarks[leftAnkle].x - landmarks[rightAnkle].x).abs();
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
    final frontView =
        (landmarks[hip].x - landmarks[shoulder].x).abs() < 0.08;
    final abduction = jointAngle(
        landmarks[hip], landmarks[shoulder], landmarks[elbow]);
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
    final angle = jointAngle(
        landmarks[shoulder], landmarks[hip], landmarks[ankle]);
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
        correction:
            'Lower your hips until your body forms a straight line.',
        severity: 'warning',
      );
    }
    return _goodForm(exerciseName);
  }

  static FormCorrection _evaluateLunge(
      String exerciseName, List<PoseLandmark> landmarks) {
    final left =
        areVisible(landmarks, const [leftHip, leftKnee, leftAnkle]);
    final right =
        areVisible(landmarks, const [rightHip, rightKnee, rightAnkle]);
    if (!left && !right) {
      return _framing(exerciseName, 'hips, knees and ankles');
    }
    final side = left ? _leftLeg : _rightLeg;
    final knee = jointAngle(landmarks[side.hip],
        landmarks[side.knee], landmarks[side.ankle]);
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
        correction:
            'Step back so your $bodyParts stay in the frame.',
        severity: 'info',
      );

  static FormCorrection _goodForm(String exerciseName) => FormCorrection(
        exerciseName: exerciseName,
        issue: 'Form looks good',
        correction:
            'Key joints are visible. Keep the movement controlled.',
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

  bool update(String exerciseName, List<PoseLandmark> landmarks) {
    final name = exerciseName.toLowerCase();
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

  void reset() {
    count = 0;
    _down = false;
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
