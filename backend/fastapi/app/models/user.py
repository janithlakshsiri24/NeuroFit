from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class UserProfileSync(BaseModel):
    """Profile fields accepted from the client.

    Every string bound matches the column width in
    ``backend/database/postgres/init.sql``. Without them an oversized value
    reached PostgreSQL and came back as a 500 rather than a validation error
    naming the offending field. Numeric bounds reject values no real profile
    holds while staying far outside normal human ranges.
    """

    model_config = ConfigDict(populate_by_name=True)

    id: str = Field(min_length=1, max_length=128)
    email: str = Field(max_length=255)
    display_name: str = Field(alias="displayName", max_length=120)
    age: int = Field(default=0, ge=0, le=120)
    gender: str = Field(default="", max_length=40)
    height_cm: float = Field(default=0, alias="heightCm", ge=0, le=300)
    weight_kg: float = Field(default=0, alias="weightKg", ge=0, le=650)
    fitness_goal: str = Field(default="general_fitness", alias="fitnessGoal", max_length=80)
    workout_days_per_week: int = Field(default=3, alias="workoutDaysPerWeek", ge=0, le=7)
    activity_level: str = Field(default="moderate", alias="activityLevel", max_length=40)
    experience_level: str = Field(default="beginner", alias="experienceLevel", max_length=40)
    onboarding_complete: bool = Field(default=False, alias="isOnboardingComplete")
    created_at: datetime = Field(alias="createdAt")
