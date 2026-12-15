from pydantic import BaseModel
from datetime import datetime
from typing import Optional

class BiometricDataPoint(BaseModel):
    timestamp: datetime
    user_id: str
    heart_rate: Optional[float] = None
    hrv: Optional[float] = None
    steps: Optional[int] = None
    calories_burned: Optional[float] = None
    blood_oxygen: Optional[float] = None
    respiratory_rate: Optional[int] = None
    skin_temperature: Optional[float] = None
    sleep_minutes: Optional[int] = None
    stress_score: Optional[int] = None

class BiometricQuery(BaseModel):
    user_id: str
    start_date: datetime
    end_date: datetime
