from fastapi import APIRouter, HTTPException, Depends, Query, Response
from ..models.workout import WorkoutPlan, WorkoutSession
from ..services.workout_engine import engine as workout_engine
from ..database.mongodb import mongodb
from .training import identity

router = APIRouter(prefix="/api/workout", tags=["workout"])

@router.get("/recommend", response_model=WorkoutPlan)
async def recommend_workout(score: int = Query(default=75, ge=0, le=100)):
    return workout_engine.recommend(score)

@router.get("/exercises")
async def get_exercise_library():
    return workout_engine.EXERCISE_LIBRARY


@router.post("/session", status_code=201)
async def start_workout_session(
    session: WorkoutSession, response: Response, user: dict = Depends(identity)
):
    if session.user_id != user["uid"]:
        raise HTTPException(status_code=403, detail="This session belongs to another account")
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    payload = session.model_dump(by_alias=True, mode="json")
    created = await mongodb.save_workout_session(payload)
    # 201 states that a session was created. Re-posting an existing id replaces
    # it, which is an update, so say so rather than claiming a new resource.
    if not created:
        response.status_code = 200
    return payload


@router.put("/session/{session_id}")
async def update_workout_session(session_id: str, session: WorkoutSession, user: dict = Depends(identity)):
    if session.user_id != user["uid"]:
        raise HTTPException(status_code=403, detail="This session belongs to another account")
    if session.id != session_id:
        raise HTTPException(status_code=400, detail="Session ID does not match")
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    payload = session.model_dump(by_alias=True, mode="json")
    await mongodb.save_workout_session(payload)
    return {"updated": True}
