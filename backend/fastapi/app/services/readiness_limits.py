"""Shared per-account request limits for readiness calculations."""
from datetime import datetime, timedelta, timezone
from time import time

from fastapi import HTTPException
from pymongo import ReturnDocument

_WINDOW_SECONDS = 60
_MAX_REQUESTS = 20


async def enforce_readiness_limit(uid: str, route: str, database) -> None:
    if database is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    window = int(time() // _WINDOW_SECONDS)
    expires = datetime.now(timezone.utc) + timedelta(seconds=2 * _WINDOW_SECONDS)
    key = f"{uid}:{route}:{window}"
    counter = await database.readiness_rate_limits.find_one_and_update(
        {"_id": key},
        {
            "$inc": {"count": 1},
            "$setOnInsert": {"uid": uid, "expires_at": expires},
        },
        upsert=True,
        return_document=ReturnDocument.AFTER,
    )
    if counter["count"] > _MAX_REQUESTS:
        raise HTTPException(429, "Readiness request limit reached; try again shortly")
