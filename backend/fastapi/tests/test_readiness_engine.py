import unittest

from app.services.readiness_engine import ReadinessEngine


class ReadinessEngineTests(unittest.TestCase):
    def setUp(self):
        self.engine = ReadinessEngine()

    def test_missing_signals_are_reported_and_not_scored_as_defaults(self):
        result = self.engine.calculate(resting_hr=58)
        self.assertIsNone(result["score"])
        self.assertIsNone(result["recovery_quality"])
        self.assertEqual(result["signals_used"], [])
        self.assertEqual(result["signals_missing"],
                         ["hrv", "sleep", "stress", "active_calories"])

    def test_average_uses_only_present_scored_components(self):
        result = self.engine.calculate(hrv_ms=70, sleep_hours=None,
                                       stress_level=0, resting_hr=None)
        self.assertEqual(result["score"], 88)
        self.assertEqual(result["signals_used"], ["hrv", "stress"])
        self.assertEqual(result["signals_missing"],
                         ["sleep", "resting_hr", "active_calories"])

    def test_zero_stress_is_a_measured_low_value(self):
        self.assertEqual(self.engine.calculate(stress_level=0)["score"], 85)

    def test_resting_heart_rate_adjusts_only_when_present(self):
        baseline = self.engine.calculate(hrv_ms=70, sleep_hours=8, stress_level=30)
        adjusted = self.engine.calculate(hrv_ms=70, sleep_hours=8, stress_level=30,
                                         resting_hr=80)
        self.assertEqual(baseline["score"], 88)
        self.assertEqual(adjusted["score"], 71)

    def test_active_calories_apply_bounded_training_load_penalty(self):
        baseline = self.engine.calculate(
            hrv_ms=70, sleep_hours=8, stress_level=30
        )
        loaded = self.engine.calculate(
            hrv_ms=70, sleep_hours=8, stress_level=30,
            active_calories=1200,
        )
        self.assertLess(loaded["score"], baseline["score"])
        self.assertEqual(loaded["active_calories"], 1200)
        self.assertIn("active_calories", loaded["signals_used"])

    def test_active_calories_apply_bounded_training_load_penalty(self):
        baseline = self.engine.calculate(
            hrv_ms=70, sleep_hours=8, stress_level=30
        )
        loaded = self.engine.calculate(
            hrv_ms=70, sleep_hours=8, stress_level=30,
            active_calories=1200,
        )
        self.assertLess(loaded["score"], baseline["score"])
        self.assertEqual(loaded["active_calories"], 1200)
        self.assertIn("active_calories", loaded["signals_used"])


if __name__ == "__main__":
    unittest.main()
