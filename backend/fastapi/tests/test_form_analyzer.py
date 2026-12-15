import unittest

from app.services.form_analyzer import FormAnalyzer


class FormAnalyzerTests(unittest.TestCase):
    def setUp(self):
        self.analyzer = FormAnalyzer()

    def test_unknown_exercise_is_ignored(self):
        self.assertIsNone(
            self.analyzer.analyze("jumping jack", {"knee_separation_ratio": 0.2})
        )

    def test_deep_knee_flexion_alone_is_not_valgus(self):
        # The old rule treated any knee angle below 60 as valgus. A deep but
        # well-aligned squat is not valgus.
        self.assertIsNone(
            self.analyzer.analyze("bodyweight squat", {"knee_angle": 45})
        )

    def test_narrow_knee_separation_is_valgus(self):
        issue = self.analyzer.analyze(
            "bodyweight squat", {"knee_separation_ratio": 0.7}
        )
        self.assertIsNotNone(issue)
        self.assertEqual(issue.issue, "Knees caving inward")

    def test_shallow_squat_returns_a_depth_issue(self):
        issue = self.analyzer.analyze(
            "squat", {"knee_angle": 100, "hip_angle": 130}
        )
        self.assertIsNotNone(issue)
        self.assertEqual(issue.issue, "Squat depth")

    def test_parallel_squat_passes_the_depth_rule(self):
        self.assertIsNone(
            self.analyzer.analyze("squat", {"knee_angle": 90, "hip_angle": 100})
        )

    def test_elbow_abduction_flare_is_flagged(self):
        issue = self.analyzer.analyze(
            "push-up", {"elbow_abduction_angle": 90}
        )
        self.assertIsNotNone(issue)
        self.assertEqual(issue.issue, "Elbows flaring")

    def test_tucked_elbows_pass(self):
        self.assertIsNone(
            self.analyzer.analyze("push-up", {"elbow_abduction_angle": 40})
        )

    def test_plank_sag_and_pike_are_distinguished(self):
        sag = self.analyzer.analyze(
            "plank", {"hip_angle": 160, "hip_offset": 0.1}
        )
        pike = self.analyzer.analyze(
            "plank", {"hip_angle": 160, "hip_offset": -0.1}
        )
        self.assertEqual(sag.issue, "Hips sagging")
        self.assertEqual(pike.issue, "Hips piking")

    def test_flat_plank_passes(self):
        self.assertIsNone(
            self.analyzer.analyze("plank", {"hip_angle": 180, "hip_offset": 0})
        )


if __name__ == "__main__":
    unittest.main()
