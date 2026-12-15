from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class UserProfileSync(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    id: str
    email: str
    display_name: str = Field(alias="displayName")
    age: int = 0
    gender: str = ""
    height_cm: float = Field(default=0, alias="heightCm")
    weight_kg: float = Field(default=0, alias="weightKg")
    fitness_goal: str = Field(default="general_fitness", alias="fitnessGoal")
    workout_days_per_week: int = Field(default=3, alias="workoutDaysPerWeek")
    activity_level: str = Field(default="moderate", alias="activityLevel")
    experience_level: str = Field(default="beginner", alias="experienceLevel")
    onboarding_complete: bool = Field(default=False, alias="isOnboardingComplete")
    created_at: datetime = Field(alias="createdAt")
