from typing import Optional


class FormIssue:
    def __init__(self, exercise: str, issue: str,
                 correction: str, severity: str):
        self.exercise = exercise
        self.issue = issue
        self.correction = correction
        self.severity = severity

    def dict(self):
        return {
            "exercise": self.exercise,
            "issue": self.issue,
            "correction": self.correction,
            "severity": self.severity,
        }


class FormAnalyzer:
    """Rule-based form checks over pre-computed joint angles.

    The inputs are deliberately explicit about view-dependent proxies:

    * ``knee_separation_ratio`` - frontal-plane knees/ankles width ratio.
    * ``hip_angle`` - sagittal shoulder-hip-knee angle.
    * ``elbow_abduction_angle`` - angle between torso and upper arm.
    * ``hip_offset`` - signed hip distance from the shoulder-ankle line;
      positive means the hips are below the line (sagging).

    A knee-flexion angle alone cannot identify valgus, so it is no longer used
    for that rule.
    """

    VALGUS_RATIO = 0.85
    SQUAT_DEPTH_KNEE = 140.0
    SQUAT_DEPTH_HIP = 115.0
    ELBOW_ABDUCTION = 75.0
    PLANK_SAG_DEVIATION = 15.0
    PLANK_PIKE_ANGLE = 155.0

    def analyze(self, exercise_name: str,
                joint_angles: dict) -> Optional[FormIssue]:
        if not joint_angles:
            return None

        key = exercise_name.lower().replace("-", "_").replace(" ", "_")
        if "squat" in key:
            return self._squat(exercise_name, joint_angles)
        if "push" in key:
            return self._push_up(exercise_name, joint_angles)
        if "plank" in key:
            return self._plank(exercise_name, joint_angles)
        if "lunge" in key:
            return self._lunge(exercise_name, joint_angles)
        return None

    def _squat(self, exercise_name: str,
               angles: dict) -> Optional[FormIssue]:
        ratio = self._first(angles, "knee_separation_ratio")
        if ratio is not None and ratio < self.VALGUS_RATIO:
            return FormIssue(
                exercise_name,
                "Knees caving inward",
                "Push your knees out so they track over your toes.",
                "warning",
            )

        knee = self._first(
            angles, "knee_angle", "left_knee_angle", "right_knee_angle")
        hip = self._first(
            angles, "hip_angle", "left_hip_angle", "right_hip_angle")
        if (knee is not None and hip is not None
                and knee < self.SQUAT_DEPTH_KNEE
                and hip > self.SQUAT_DEPTH_HIP):
            return FormIssue(
                exercise_name,
                "Squat depth",
                "Lower your hips until your thighs are parallel to the floor.",
                "warning",
            )
        return None

    def _push_up(self, exercise_name: str,
                 angles: dict) -> Optional[FormIssue]:
        abduction = self._first(
            angles, "elbow_abduction_angle", "torso_arm_angle")
        if abduction is not None and abduction > self.ELBOW_ABDUCTION:
            return FormIssue(
                exercise_name,
                "Elbows flaring",
                "Tuck your elbows to about 45 degrees from your torso.",
                "warning",
            )
        return None

    def _plank(self, exercise_name: str,
               angles: dict) -> Optional[FormIssue]:
        hip = self._first(
            angles, "hip_angle", "left_hip_angle", "right_hip_angle")
        if hip is None:
            return None
        offset = self._first(angles, "hip_offset", "hip_vertical_offset")
        deviation = abs(180.0 - hip)

        if hip < self.PLANK_PIKE_ANGLE:
            return FormIssue(
                exercise_name,
                "Hips piking",
                "Lower your hips until your body forms a straight line.",
                "warning",
            )
        if deviation > self.PLANK_SAG_DEVIATION:
            if offset is not None and offset < 0:
                return FormIssue(
                    exercise_name,
                    "Hips piking",
                    "Lower your hips until your body forms a straight line.",
                    "warning",
                )
            return FormIssue(
                exercise_name,
                "Hips sagging",
                "Engage your core and glutes to lift your hips.",
                "warning",
            )
        return None

    def _lunge(self, exercise_name: str,
               angles: dict) -> Optional[FormIssue]:
        knee = self._first(
            angles, "knee_angle", "left_knee_angle", "right_knee_angle")
        if knee is not None and knee < 70:
            return FormIssue(
                exercise_name,
                "Lunge depth",
                "Keep the front knee bent to about 90 degrees.",
                "warning",
            )
        return None

    @staticmethod
    def _first(angles: dict, *keys: str) -> Optional[float]:
        for key in keys:
            value = angles.get(key)
            if value is not None:
                return float(value)
        return None


analyzer = FormAnalyzer()
