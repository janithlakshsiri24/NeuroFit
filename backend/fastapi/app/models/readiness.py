from pydantic import BaseModel, ConfigDict, Field
from datetime import datetime
from typing import Optional

class BiometricInput(BaseModel):
    """Bounds reject impossible readings before they reach the scorer.

    The ranges are deliberately wide: they exclude values no human sensor
    produces rather than values a clinician would question.
    """

    model_config = ConfigDict(populate_by_name=True)

    hrv_ms: Optional[float] = Field(default=None, ge=0, le=500)
    resting_hr: Optional[int] = Field(default=None, ge=20, le=250)
    sleep_hours: Optional[float] = Field(default=None, ge=0, le=24)
    stress_level: Optional[int] = Field(default=None, ge=0, le=100)
    active_calories: Optional[float] = Field(default=None, ge=0, le=20_000)
    # Accepted for forward compatibility; the current scorer does not read them.
    heart_rate: Optional[float] = Field(default=None, ge=20, le=250)
    steps: Optional[int] = Field(default=None, ge=0, le=200_000)
    blood_oxygen: Optional[float] = Field(default=None, ge=50, le=100)

class ReadinessScore(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    date: datetime
    # Canonical UTC calendar day. One stored score per user per day is keyed on
    # this, because `date` carries microseconds and never matched itself.
    day: Optional[str] = None
    score: Optional[int] = None
    hrv: Optional[float] = None
    resting_hr: Optional[int] = None
    sleep_hours: Optional[float] = None
    stress_level: Optional[int] = None
    active_calories: Optional[float] = None
    recovery_quality: Optional[float] = None
    recommendation: str
    category: str
    signals_used: list[str] = Field(default_factory=list)
    signals_missing: list[str] = Field(default_factory=list)
