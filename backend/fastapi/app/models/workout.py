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
    # user_id has no default: the route compares it against the verified token,
    # and a default of "local-user" only ever masked a client that forgot to
    # set it.
    id: str = Field(min_length=1, max_length=160)
    workout_plan_id: str = Field(min_length=1, max_length=160)
    user_id: str = Field(min_length=1, max_length=128)
    start_time: datetime
    end_time: Optional[datetime] = None
    status: str = Field(default="active", pattern="^(active|completed|abandoned)$")
    calories_burned: int = Field(default=0, ge=0, le=100_000)
    average_heart_rate: int = Field(default=0, ge=0, le=250)
    form_corrections: int = Field(default=0, ge=0, le=100_000)
    completed_exercises: List["CompletedExercise"] = Field(default_factory=list, max_length=200)
    notes: Optional[str] = Field(default=None, max_length=4000)

class CompletedExercise(ApiModel):
    exercise_id: str = Field(min_length=1, max_length=160)
    completed_sets: int = Field(ge=0, le=100)
    completed_reps: int = Field(ge=0, le=10_000)
    form_correct: bool = True
    corrections: List[str] = Field(default_factory=list, max_length=100)
