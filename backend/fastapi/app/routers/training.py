"""Authenticated, append-only training synchronization and optional coaching."""
import asyncio
import json
import os
import time
from datetime import datetime, timezone
from typing import Any

from bson import ObjectId
from fastapi import APIRouter, Depends, Header, HTTPException
from pydantic import BaseModel, Field

from ..database.mongodb import mongodb

router = APIRouter(prefix="/api/training", tags=["training"])


async def identity(authorization: str = Header(default="")) -> dict:
    if not authorization.startswith("Bearer "):
        raise HTTPException(401, "Sign in to synchronize your training")
    try:
        import firebase_admin
        from firebase_admin import auth
        try:
            firebase_admin.get_app()
        except ValueError:
            project = os.getenv("FIREBASE_PROJECT_ID")
            if not project:
                raise HTTPException(503, "Set FIREBASE_PROJECT_ID on the server")
            firebase_admin.initialize_app(options={"projectId": project})
        return await asyncio.to_thread(
            auth.verify_id_token, authorization[7:], check_revoked=True
        )
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(401, "Your sign-in expired; sign in again") from error


def database():
    if mongodb.db is None:
        raise HTTPException(503, "MongoDB is unavailable")
    return mongodb.db


class Operation(BaseModel):
    id: str = Field(min_length=1, max_length=160)
    entity: str = Field(min_length=1, max_length=160)
    kind: str = Field(pattern="^(routine|session|exercise|weight|settings|form_event)$")
    clock: int = Field(ge=0)
    device: str = Field(min_length=1, max_length=120)
    fields: dict[str, Any]
    base: dict[str, Any] = Field(default_factory=dict)


class SyncBatch(BaseModel):
    operations: list[Operation] = Field(default_factory=list, max_length=500)


@router.post("/sync")
async def synchronize(batch: SyncBatch, user: dict = Depends(identity)):
    db = database()
    await db.training_operations.create_index([("uid", 1), ("id", 1)], unique=True)
    await db.training_operations.create_index([("uid", 1), ("_id", 1)])
    accepted = []
    for operation in batch.operations:
        document = operation.model_dump()
        if len(json.dumps(document)) > 256_000:
            raise HTTPException(413, "A training edit is too large")
        result = await db.training_operations.update_one(
            {"uid": user["uid"], "id": document["id"]},
            {"$setOnInsert": {**document, "uid": user["uid"],
                              "receivedAt": datetime.now(timezone.utc)}}, upsert=True,
        )
        if result.upserted_id:
            await audit(user["uid"], "training.edit", document["kind"])
        accepted.append(document["id"])
    return {"accepted": accepted}


@router.get("/sync")
async def pull(after: str | None = None, user: dict = Depends(identity)):
    query: dict = {"uid": user["uid"]}
    if after:
        try:
            query["_id"] = {"$gt": ObjectId(after)}
        except Exception as error:
            raise HTTPException(400, "Invalid synchronization cursor") from error
    rows = await database().training_operations.find(query).sort("_id", 1).limit(500).to_list(500)
    cursor = str(rows[-1]["_id"]) if rows else after
    return {"operations": [{k: v for k, v in row.items()
                            if k not in ("_id", "uid", "receivedAt")} for row in rows],
            "cursor": cursor, "hasMore": len(rows) == 500}


async def audit(uid: str, action: str, subject: str):
    await database().training_audit.insert_one({"uid": uid, "action": action,
        "subject": subject, "at": datetime.now(timezone.utc)})


@router.get("/admin")
async def admin(user: dict = Depends(identity)):
    allowed = set(filter(None, os.getenv("ADMIN_UIDS", "").split(",")))
    if user["uid"] not in allowed:
        raise HTTPException(403, "Administrator access is required")
    db = database()
    events = await db.training_audit.find({}, {"_id": 0}).sort("at", -1).limit(100).to_list(100)
    return {"profiles": await db.training_operations.distinct("uid"),
            "edits": await db.training_operations.count_documents({}), "activity": events}


class CoachRequest(BaseModel):
    goal: str = Field(max_length=1000)
    days: int = Field(ge=1, le=7)
    equipment: str = Field(max_length=500)
    readiness: int | None = Field(default=None, ge=0, le=100)
    history: list[dict] = Field(default_factory=list, max_length=20)

class DraftExercise(BaseModel):
    name: str = Field(min_length=1, max_length=200)
    sets: int = Field(ge=1, le=12)
    reps: int = Field(ge=1, le=100)
    rest: int = Field(ge=0, le=600)

class DraftDay(BaseModel):
    weekday: int = Field(ge=1, le=7)
    name: str = Field(min_length=1, max_length=200)
    exercises: list[DraftExercise] = Field(min_length=1, max_length=20)

class RoutineDraft(BaseModel):
    name: str = Field(max_length=200)
    explanation: str = Field(max_length=4000)
    days: list[DraftDay] = Field(min_length=1, max_length=7)


@router.post("/coach")
async def coach(request: CoachRequest, user: dict = Depends(identity)):
    """Key and endpoint belong to the operator; never accept arbitrary URLs."""
    import httpx
    key = os.getenv("COACH_API_KEY")
    endpoint = os.getenv("COACH_BASE_URL", "http://127.0.0.1:11434/v1").rstrip("/")
    if not key and not endpoint.startswith("http://127.0.0.1:"):
        raise HTTPException(503, "The AI coach needs a provider key on the server")
    if not endpoint.startswith(("https://", "http://127.0.0.1:")):
        raise HTTPException(503, "Use HTTPS for the AI provider")
    prompt = (
        "Draft a conservative exercise routine for each training day. "
        "Return JSON only: {\"name\":str,\"explanation\":str,\"days\":["
        "{\"weekday\":1..7,\"name\":str,\"exercises\":[{\"name\":str,\"sets\":int,\"reps\":int,\"rest\":int}]}]}. "
        "Use the user's readiness, available equipment and logged history. Do not diagnose disease. "
        "Do not promise outcomes. All changes require user review. User input follows: "
        + request.model_dump_json()
    )
    try:
        async with httpx.AsyncClient(timeout=60) as client:
            response = await client.post(endpoint + "/chat/completions",
                headers={"Authorization": "Bearer " + (key or "ollama")},
                json={"model": os.getenv("COACH_MODEL", "llama3.2"),
                      "messages": [{"role": "user", "content": prompt}],
                      "temperature": 0.3})
            response.raise_for_status()
            content = response.json()["choices"][0]["message"]["content"]
        draft = json.loads(content.strip().removeprefix("```json").removeprefix("```").removesuffix("```"))
        draft = RoutineDraft.model_validate(draft).model_dump()
        await audit(user["uid"], "coach.draft", "weekly routine")
        return {"draft": draft}
    except Exception as error:
        raise HTTPException(502, "The coach did not return a usable draft; no routines changed") from error


class CoachChatPayload(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    readiness_score: int | None = None
    fitness_goal: str | None = None


# Per-user sliding window. Kept in memory on purpose: a single API process is the
# deployment target, and the limiter must not add a database round trip to chat.
_coach_windows: dict[str, list[float]] = {}
COACH_REQUESTS_PER_MINUTE = int(os.getenv("COACH_REQUESTS_PER_MINUTE", "20"))


def enforce_coach_quota(uid: str) -> None:
    now = time.monotonic()
    window = [stamp for stamp in _coach_windows.get(uid, []) if now - stamp < 60]
    if len(window) >= COACH_REQUESTS_PER_MINUTE:
        raise HTTPException(
            429,
            "Too many coach requests; try again in a minute",
            headers={"Retry-After": "60"},
        )
    window.append(now)
    _coach_windows[uid] = window
    if len(_coach_windows) > 5000:  # drop idle accounts instead of growing forever
        for key in [k for k, v in _coach_windows.items() if not v or now - v[-1] > 600]:
            _coach_windows.pop(key, None)


@router.post("/coach/chat")
async def coach_chat(request: CoachChatPayload, user: dict = Depends(identity)):
    """Conversational AI Coach endpoint with LLM proxy or intelligent sports-science fallback."""
    enforce_coach_quota(user["uid"])
    import httpx
    key = os.getenv("COACH_API_KEY")
    endpoint = os.getenv("COACH_BASE_URL", "http://127.0.0.1:11434/v1").rstrip("/")
    system_prompt = (
        "You are NeuroFit AI Coach, an expert sports scientist and biomechanist. "
        f"The user's current readiness score is {request.readiness_score or 'Unknown'}/100 and their goal is {request.fitness_goal or 'General Fitness'}. "
        "Provide concise, evidence-based training, technique, and recovery advice. Do not diagnose medical conditions."
    )
    if endpoint and (key or endpoint.startswith("http://127.0.0.1:")):
        try:
            async with httpx.AsyncClient(timeout=10) as client:
                res = await client.post(
                    endpoint + "/chat/completions",
                    headers={"Authorization": "Bearer " + (key or "ollama")},
                    json={
                        "model": os.getenv("COACH_MODEL", "llama3.2"),
                        "messages": [
                            {"role": "system", "content": system_prompt},
                            {"role": "user", "content": request.message},
                        ],
                        "temperature": 0.5,
                        "max_tokens": 400,
                    },
                )
                if res.status_code == 200:
                    data = res.json()
                    reply = data["choices"][0]["message"]["content"]
                    return {"reply": reply}
        except Exception:
            pass

    score = request.readiness_score or 75
    msg = request.message.lower()
    if "squat" in msg or "knee" in msg:
        reply = (
            "**Squat Biomechanical Guidance**:\n"
            "• Keep knees tracking over 2nd toe; avoid knee valgus.\n"
            "• Reach parallel depth while maintaining a neutral spine.\n"
            f"• With your readiness at {score}/100, keep working sets at RPE 7-8."
        )
    elif "readiness" in msg or "train" in msg or "score" in msg:
        intensity = "High (85-90% 1RM)" if score >= 80 else "Moderate (70-80% 1RM)" if score >= 60 else "Active Recovery"
        reply = f"Your readiness score is **{score}/100**. Prescribed intensity: **{intensity}**. Prioritize recovery and strict movement tempo."
    else:
        reply = (
            f"**NeuroFit AI Coach Response**:\n"
            f"• Goal: {request.fitness_goal or 'Athletic Development'}\n"
            f"• Current Readiness: {score}/100\n"
            "Prioritize progressive overload, 2-3 minutes rest between compound sets, and sufficient sleep for optimal autonomic recovery."
        )
    return {"reply": reply}

