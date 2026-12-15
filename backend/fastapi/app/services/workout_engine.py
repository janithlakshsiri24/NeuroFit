from typing import List
from ..models.workout import Exercise, WorkoutPlan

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

    def recommend(self, readiness_score: int) -> WorkoutPlan:
        if readiness_score >= 80:
            key = "high_intensity"
        elif readiness_score >= 60:
            key = "moderate"
        elif readiness_score >= 40:
            key = "light"
        else:
            key = "recovery"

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
            readiness_threshold_min=0 if key == "recovery" else (40 if key == "light" else (60 if key == "moderate" else 80)),
            readiness_threshold_max=39 if key == "recovery" else (59 if key == "light" else (79 if key == "moderate" else 100)),
            tags=template["tags"],
        )

    def _get_exercise(self, exercise_id: str) -> Exercise:
        for ex in self.EXERCISE_LIBRARY:
            if ex.id == exercise_id:
                return ex
        return None


engine = WorkoutEngine()
