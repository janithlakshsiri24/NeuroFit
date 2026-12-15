from fastapi import APIRouter, HTTPException, Depends
from datetime import datetime
from ..models.readiness import BiometricInput, ReadinessScore
from ..services import readiness_engine
from ..database.mongodb import mongodb
from .training import identity
from ..services.readiness_limits import enforce_readiness_limit

router = APIRouter(prefix="/api/readiness", tags=["readiness"])

@router.post("/calculate", response_model=ReadinessScore)
async def calculate_readiness(data: BiometricInput, user: dict = Depends(identity)):
    await enforce_readiness_limit(user["uid"], "calculate", mongodb.db)
    await require_health_data_consent(user["uid"])
    result = readiness_engine.calculate(
        hrv_ms=data.hrv_ms,
        resting_hr=data.resting_hr,
        sleep_hours=data.sleep_hours,
        stress_level=data.stress_level,
    )
    score = ReadinessScore(
        date=datetime.now(),
        **result,
    )
    return score

@router.get("/score", response_model=ReadinessScore)
async def get_readiness_score(
    hrv: float | None = None,
    resting_hr: int | None = None,
    sleep: float | None = None,
    stress: int | None = None,
    user: dict = Depends(identity),
):
    await enforce_readiness_limit(user["uid"], "score", mongodb.db)
    await require_health_data_consent(user["uid"])
    result = readiness_engine.calculate(hrv, resting_hr, sleep, stress)
    return ReadinessScore(date=datetime.now(), **result)

@router.post("/score", response_model=ReadinessScore)
async def calculate_readiness_score(
    data: BiometricInput, user_id: str | None = None, user: dict = Depends(identity)
):
    if user_id is not None and user_id != user["uid"]:
        raise HTTPException(status_code=403, detail="This score belongs to another account")
    await enforce_readiness_limit(user["uid"], "save", mongodb.db)
    await require_health_data_consent(user["uid"])
    result = readiness_engine.calculate(
        hrv_ms=data.hrv_ms,
        resting_hr=data.resting_hr,
        sleep_hours=data.sleep_hours,
        stress_level=data.stress_level,
    )
    score = ReadinessScore(date=datetime.now(), **result)
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    await mongodb.save_readiness_score(
        user["uid"], score.model_dump(mode="json", by_alias=True)
    )
    return score


async def require_health_data_consent(uid: str) -> None:
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    consent = await mongodb.db.privacy_consents.find_one({"uid": uid})
    if not consent or consent.get("health_data_processing") is not True:
        raise HTTPException(
            status_code=403,
            detail="Enable health-data processing consent in Privacy settings first",
        )
