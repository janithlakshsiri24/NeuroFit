"""Proposal conformance: the critical-readiness safety floor and band naming.

Appendix E of the proposal requires that a critically low readiness score is
never answered with loaded or high-intensity training. The delivered engine
satisfied this only incidentally, because its lowest band happened to start at
39; nothing stated or tested the rule, so retuning the bands would have removed
the guarantee silently. These tests pin the rule itself, independently of the
band arithmetic, and pin the four proposal-named readiness categories.
"""
import unittest

from app.services.readiness_engine import ReadinessEngine
from app.services.workout_engine import WorkoutEngine, engine


class CriticalReadinessSafetyFloor(unittest.TestCase):
    """The floor must hold across the whole input range, not just the bands."""

    def test_no_loaded_training_below_the_critical_threshold(self):
        threshold = WorkoutEngine.CRITICAL_READINESS_THRESHOLD
        for score in range(0, threshold):
            with self.subTest(score=score):
                plan = engine.recommend(score)
                self.assertEqual(plan.name, "Active Recovery")
                self.assertEqual(plan.intensity, "Low")

    def test_intensity_never_high_below_the_threshold(self):
        for score in range(0, 101):
            plan = engine.recommend(score)
            if score < WorkoutEngine.CRITICAL_READINESS_THRESHOLD:
                with self.subTest(score=score):
                    self.assertNotEqual(plan.intensity, "High")

    def test_floor_survives_a_band_table_that_would_breach_it(self):
        """The guarantee must not depend on how the bands are tuned.

        A future edit that made the top band start at zero would, without the
        floor, prescribe high-intensity training to someone in critical
        recovery. The floor is what prevents that, so it is tested directly.
        """
        reckless = WorkoutEngine()
        reckless._band_for = lambda score: "high_intensity"
        for score in (0, 5, 24):
            with self.subTest(score=score):
                plan = reckless.recommend(score)
                self.assertEqual(plan.intensity, "Low")
                self.assertEqual(plan.name, "Active Recovery")

    def test_the_floor_does_not_suppress_legitimate_training(self):
        threshold = WorkoutEngine.CRITICAL_READINESS_THRESHOLD
        for score in range(threshold, 101):
            with self.subTest(score=score):
                plan = engine.recommend(score)
                expected = engine._band_for(score)
                self.assertEqual(
                    plan.id, f"plan_{expected}_{score}",
                    "a score at or above the threshold must keep its band",
                )

    def test_every_band_reports_the_range_it_covers(self):
        for score in range(0, 101):
            plan = engine.recommend(score)
            with self.subTest(score=score):
                self.assertLessEqual(plan.readiness_threshold_min,
                                     plan.readiness_threshold_max)
                if score >= WorkoutEngine.CRITICAL_READINESS_THRESHOLD:
                    self.assertGreaterEqual(score, plan.readiness_threshold_min)
                    self.assertLessEqual(score, plan.readiness_threshold_max)

    def test_bands_tile_the_whole_range_without_gaps_or_overlap(self):
        spans = sorted(WorkoutEngine.BAND_THRESHOLDS.values())
        self.assertEqual(spans[0][0], 0)
        self.assertEqual(spans[-1][1], 100)
        for (_, end), (start, _) in zip(spans, spans[1:]):
            self.assertEqual(start, end + 1)


class ProposalReadinessCategories(unittest.TestCase):
    """The proposal names four categories; the engine used to name two wrongly."""

    def setUp(self):
        self.engine = ReadinessEngine()

    def test_boundaries_use_the_proposal_names(self):
        expected = {
            100: "optimal", 80: "optimal",
            79: "moderate", 60: "moderate",
            59: "compromised", 40: "compromised",
            39: "critical_recovery", 0: "critical_recovery",
        }
        for score, category in expected.items():
            with self.subTest(score=score):
                self.assertEqual(self.engine._categorize(score), category)

    def test_no_score_falls_outside_the_four_categories(self):
        allowed = {"optimal", "moderate", "compromised", "critical_recovery"}
        for score in range(0, 101):
            with self.subTest(score=score):
                self.assertIn(self.engine._categorize(score), allowed)

    def test_the_critical_threshold_sits_inside_critical_recovery(self):
        """The safety floor and the category vocabulary must agree."""
        below = WorkoutEngine.CRITICAL_READINESS_THRESHOLD - 1
        self.assertEqual(self.engine._categorize(below), "critical_recovery")


if __name__ == "__main__":
    unittest.main()
