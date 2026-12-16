"""Shared per-account request limits.

The counters live in MongoDB rather than in process memory so that the limit
holds across workers and restarts, and expire through a TTL index.
"""
from datetime import datetime, timedelta, timezone
from time import time

from fastapi import HTTPException
from pymongo import ReturnDocument

_WINDOW_SECONDS = 60
_MAX_REQUESTS = 20


async def enforce_rate_limit(
    uid: str,
    route: str,
    database,
    *,
    max_requests: int = _MAX_REQUESTS,
    window_seconds: int = _WINDOW_SECONDS,
    message: str = "Request limit reached; try again shortly",
) -> None:
    if database is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    window = int(time() // window_seconds)
    expires = datetime.now(timezone.utc) + timedelta(seconds=2 * window_seconds)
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
    if counter["count"] > max_requests:
        raise HTTPException(429, message, headers={"Retry-After": str(window_seconds)})


async def enforce_readiness_limit(uid: str, route: str, database) -> None:
    await enforce_rate_limit(
        uid,
        route,
        database,
        message="Readiness request limit reached; try again shortly",
    )
