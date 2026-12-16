import logging
from typing import List
from ..models.workout import Exercise, WorkoutPlan

logger = logging.getLogger(__name__)

class WorkoutEngine:
    EXERCISE_LIBRARY = [
        Exercise(id="ex1", name="Push Ups", description="Classic chest exercise",
                 muscle_group="Chest", difficulty="Beginner", sets=3, reps=10,
                 duration_seconds=60, form_tips=["Keep body straight", "Elbows at 45°"],
                 category="strength"),
        Exercise(id="ex2", name="Bodyweight Squats", description="Lower body movement",
                 muscle_group="Legs", difficulty="Beginner", sets=3, reps=12,
                 duration_seconds=60, form_tips=["Heels down", "Knees over toes"],
                 category="strength"),
        Exercise(id="ex3", name="Plank", description="Core stability",
                 muscle_group="Core", difficulty="Beginner", sets=3, reps=1,
                 duration_seconds=30, form_tips=["Straight line", "Engage core"],
                 category="core"),
        Exercise(id="ex4", name="Lunges", description="Unilateral leg exercise",
                 muscle_group="Legs", difficulty="Intermediate", sets=3, reps=10,
                 duration_seconds=60, form_tips=["Knee aligned", "Torso upright"],
                 category="strength"),
        Exercise(id="ex5", name="Dumbbell Rows", description="Back exercise",
                 muscle_group="Back", difficulty="Intermediate", sets=3, reps=10,
                 duration_seconds=60, form_tips=["Flat back", "Elbow up"],
                 category="strength"),
        Exercise(id="ex6", name="Glute Bridges", description="Hip activation",
                 muscle_group="Glutes", difficulty="Beginner", sets=3, reps=12,
                 duration_seconds=45, form_tips=["Squeeze glutes", "Neutral spine"],
                 category="strength"),
        Exercise(id="ex7", name="Bird Dogs", description="Core stability",
                 muscle_group="Core", difficulty="Intermediate", sets=3, reps=8,
                 duration_seconds=45, form_tips=["Slow & controlled", "Don't arch"],
                 category="core"),
        Exercise(id="ex8", name="Child's Pose", description="Restorative stretch",
                 muscle_group="Full Body", difficulty="Beginner", sets=1, reps=1,
                 duration_seconds=60, form_tips=["Breathe deep", "Relax shoulders"],
                 category="flexibility"),
    ]

    WORKOUT_TEMPLATES = {
        "high_intensity": {
            "name": "Full Body Strength",
            "intensity": "High",
            "duration": 45,
            "exercise_ids": ["ex1", "ex2", "ex4", "ex5", "ex3"],
            "tags": ["Strength", "Full Body", "High Intensity"],
        },
        "moderate": {
            "name": "Moderate Circuit",
            "intensity": "Moderate",
            "duration": 35,
            "exercise_ids": ["ex2", "ex6", "ex3", "ex7"],
            "tags": ["Circuit", "Moderate", "Full Body"],
        },
        "light": {
            "name": "Light Mobility",
            "intensity": "Low",
            "duration": 25,
            "exercise_ids": ["ex6", "ex7", "ex8"],
            "tags": ["Mobility", "Light", "Recovery"],
        },
        "recovery": {
            "name": "Active Recovery",
            "intensity": "Low",
            "duration": 20,
            "exercise_ids": ["ex8"],
            "tags": ["Recovery", "Stretching", "Low Impact"],
        },
    }

    # Proposal Appendix E: below this readiness the athlete is in critical
    # recovery and must never be prescribed loaded or high-intensity training,
    # whatever the band arithmetic below happens to produce. Kept as an
    # explicit, separately tested rule so that retuning the bands cannot
    # silently remove the safety floor.
    CRITICAL_READINESS_THRESHOLD = 25

    # (minimum, maximum) readiness each band is responsible for.
    BAND_THRESHOLDS = {
        "recovery": (0, 39),
        "light": (40, 59),
        "moderate": (60, 79),
        "high_intensity": (80, 100),
    }

    def _band_for(self, readiness_score: int) -> str:
        if readiness_score >= 80:
            return "high_intensity"
        if readiness_score >= 60:
            return "moderate"
        if readiness_score >= 40:
            return "light"
        return "recovery"

    def _apply_safety_floor(self, key: str, readiness_score: int) -> str:
        """Force active recovery when readiness is critically low.

        This is deliberately redundant with the current bands. It is the
        auditable expression of the safety requirement, so that the guarantee
        survives any future change to :meth:`_band_for`.
        """
        if readiness_score < self.CRITICAL_READINESS_THRESHOLD and key != "recovery":
            logger.warning(
                "Readiness %s is below the critical threshold %s; "
                "downgrading %s to active recovery.",
                readiness_score, self.CRITICAL_READINESS_THRESHOLD, key,
            )
            return "recovery"
        return key

    def recommend(self, readiness_score: int) -> WorkoutPlan:
        key = self._apply_safety_floor(
            self._band_for(readiness_score), readiness_score)

        template = self.WORKOUT_TEMPLATES[key]
        exercises = [self._get_exercise(eid) for eid in template["exercise_ids"]]
        exercises = [e for e in exercises if e is not None]

        return WorkoutPlan(
            id=f"plan_{key}_{readiness_score}",
            name=template["name"],
            description=f"Based on readiness score of {readiness_score}",
            intensity=template["intensity"],
            duration_minutes=template["duration"],
            exercises=exercises,
            readiness_threshold_min=self.BAND_THRESHOLDS[key][0],
            readiness_threshold_max=self.BAND_THRESHOLDS[key][1],
            tags=template["tags"],
        )

    def _get_exercise(self, exercise_id: str) -> Exercise:
        for ex in self.EXERCISE_LIBRARY:
            if ex.id == exercise_id:
                return ex
        return None


engine = WorkoutEngine()
