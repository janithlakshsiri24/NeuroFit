from pydantic import BaseModel, ConfigDict, Field
from datetime import datetime
from typing import Optional

class BiometricInput(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    hrv_ms: Optional[float] = None
    resting_hr: Optional[int] = None
    sleep_hours: Optional[float] = None
    stress_level: Optional[int] = None
    heart_rate: Optional[float] = None
    steps: Optional[int] = None
    blood_oxygen: Optional[float] = None

class ReadinessScore(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    date: datetime
    score: Optional[int] = None
    hrv: Optional[float] = None
    resting_hr: Optional[int] = None
    sleep_hours: Optional[float] = None
    stress_level: Optional[int] = None
    recovery_quality: Optional[float] = None
    recommendation: str
    category: str
    signals_used: list[str] = Field(default_factory=list)
    signals_missing: list[str] = Field(default_factory=list)
