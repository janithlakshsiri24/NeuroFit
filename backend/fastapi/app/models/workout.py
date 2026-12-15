from pydantic import BaseModel, ConfigDict, Field
from datetime import datetime
from typing import List, Optional

def _to_camel(name: str) -> str:
    first, *rest = name.split("_")
    return first + "".join(part.capitalize() for part in rest)


class ApiModel(BaseModel):
    model_config = ConfigDict(
        alias_generator=_to_camel,
        populate_by_name=True,
    )

class Exercise(ApiModel):
    id: str
    name: str
    description: str
    muscle_group: str
    difficulty: str
    sets: int
    reps: int
    duration_seconds: int
    video_tutorial_id: str = ""
    form_tips: List[str] = Field(default_factory=list)
    category: str

class WorkoutPlan(ApiModel):
    id: str
    name: str
    description: str
    intensity: str
    duration_minutes: int
    exercises: List[Exercise]
    readiness_threshold_min: int
    readiness_threshold_max: int
    tags: List[str] = Field(default_factory=list)

class WorkoutSession(ApiModel):
    id: str
    workout_plan_id: str
    user_id: str = "local-user"
    start_time: datetime
    end_time: Optional[datetime] = None
    status: str = "active"
    calories_burned: int = 0
    average_heart_rate: int = 0
    form_corrections: int = 0
    completed_exercises: List["CompletedExercise"] = Field(default_factory=list)
    notes: Optional[str] = None

class CompletedExercise(ApiModel):
    exercise_id: str
    completed_sets: int
    completed_reps: int
    form_correct: bool = True
    corrections: List[str] = Field(default_factory=list)
