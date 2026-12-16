"""Backend YouTube search with bounded cache and request throttling."""
import asyncio
import html
import os
import time
from urllib.parse import urlencode
import httpx
from fastapi import APIRouter, Depends, Query
from ..database.mongodb import mongodb
from ..services.readiness_limits import enforce_rate_limit
from .training import identity

router = APIRouter(prefix="/api/guidance", tags=["guidance"])
_cache = {}
_lock = asyncio.Lock()
_last_search = 0.0

@router.get("/videos")
async def videos(
    exercise: str = Query(min_length=1, max_length=120),
    issue: str = Query(default="", max_length=160),
    user: dict = Depends(identity),
):
    """Search tutorials for a signed-in user.

    Authentication and a per-account limit are required because this route
    spends the operator's YouTube quota and writes assignments to the database.
    """
    global _last_search
    await enforce_rate_limit(
        user["uid"], "guidance", mongodb.db, max_requests=10,
        message="Tutorial search limit reached; try again shortly",
    )
    query = " ".join(f"{exercise} {issue} exercise proper form tutorial".split())
    fallback = "https://www.youtube.com/results?" + urlencode({"search_query": query})
    empty = {"videos": [], "searchUrl": fallback}
    if mongodb.db is not None:
        saved = await mongodb.db.tutorial_assignments.find_one({"_id": query.casefold()})
        # An assigned tutorial is persistent content, not a short-lived search cache.
        # Playback reports removed/non-embeddable videos separately.
        if saved and saved.get("result", {}).get("videos"):
            return saved["result"]
    key = os.getenv("YOUTUBE_API_KEY", "").strip()
    if not key:
        return {**empty, "status": "not_configured", "message": "Set YOUTUBE_API_KEY in the backend CMD window and restart the backend."}
    async with _lock:
        cached = _cache.get(query.casefold())
        if cached and time.monotonic() - cached[0] < 21600:
            return cached[1]
        # Space out calls to YouTube to protect the operator's quota. Callers
        # wait their turn instead of being told the service is busy: the lock is
        # already held here, and each account's own limit bounds the queue.
        wait = 5 - (time.monotonic() - _last_search)
        if wait > 0:
            await asyncio.sleep(wait)
        _last_search = time.monotonic()
        try:
            async with httpx.AsyncClient(timeout=10) as client:
                response = await client.get("https://www.googleapis.com/youtube/v3/search", params={
                    "key": key, "part": "snippet", "q": query, "type": "video", "maxResults": 3,
                    "safeSearch": "strict", "relevanceLanguage": "en", "videoEmbeddable": "true",
                })
            if response.status_code != 200:
                # Never return Google's raw message: it can contain credential details.
                try:
                    error = response.json().get("error", {})
                    reason = next(iter(error.get("errors", [])), {}).get("reason", "unknown")
                except (ValueError, TypeError, AttributeError):
                    reason = "unknown"
                messages = {
                    "keyInvalid": "The API key is invalid. Set the correct YOUTUBE_API_KEY and restart the backend.",
                    "accessNotConfigured": "Enable YouTube Data API v3 in the Google Cloud project that owns this key.",
                    "quotaExceeded": "YouTube API quota is exhausted. Check the project's YouTube API quota before rerunning.",
                    "dailyLimitExceeded": "The project's daily YouTube API quota is exhausted.",
                    "ipRefererBlocked": "The key's application restrictions block this backend. Use a server key with matching IP restrictions.",
                    "forbidden": "Google denied this key. Check YouTube API activation and key restrictions.",
                    "rateLimitExceeded": "Google is rate-limiting requests. Wait and retry.",
                }
                safe_reason = reason if reason in messages else "unknown"
                return {**empty, "status": "unavailable", "http_status": response.status_code,
                        "reason": safe_reason,
                        "message": messages.get(safe_reason, "Google rejected the request. Check API activation, key validity and API/application restrictions.")}
            results = []
            for item in response.json().get("items", []):
                vid = item.get("id", {}).get("videoId")
                if not vid:
                    continue
                snippet = item.get("snippet", {})
                thumbnails = snippet.get("thumbnails", {})
                results.append({"videoId": vid, "title": html.unescape(snippet.get("title", "Tutorial")),
                    "channel": html.unescape(snippet.get("channelTitle", "YouTube")),
                    "thumbnail": (thumbnails.get("high") or thumbnails.get("medium") or {}).get("url", ""),
                    "url": "https://www.youtube.com/watch?" + urlencode({"v": vid}), "source": "api"})
            result = {**empty, "status": "ready" if results else "empty", "videos": results}
            if len(_cache) >= 256:
                _cache.pop(next(iter(_cache)))
            _cache[query.casefold()] = (time.monotonic(), result)
            if results and mongodb.db is not None:
                await mongodb.db.tutorial_assignments.replace_one({"_id": query.casefold()},
                    {"_id": query.casefold(), "exercise": exercise, "saved_at": time.time(),
                     "selected_video_id": results[0]["videoId"], "reviewed": False, "result": result}, upsert=True)
            return result
        except httpx.HTTPError:
            return {**empty, "status": "unavailable", "reason": "network",
                    "message": "The backend could not reach YouTube. Check internet connectivity and retry."}
        except (ValueError, TypeError):
            return {**empty, "status": "unavailable", "reason": "response",
                    "message": "YouTube returned an unexpected response. Retry later."}
