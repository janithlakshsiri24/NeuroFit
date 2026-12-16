import logging
from datetime import date as date_type, datetime, timezone
from typing import Any

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase
from pymongo.errors import DuplicateKeyError, OperationFailure

logger = logging.getLogger("neurofit.mongodb")

# MongoDB refuses to create an index whose name already exists with different
# options, and refuses a unique index when the collection already holds
# duplicates. Both situations used to abort startup. Index names are pinned here
# so that a definition can be recognised and replaced rather than collided with.
_INDEX_OPTIONS_CONFLICT = (85, 86)


def readiness_day(moment: datetime | None = None) -> str:
    """Canonical UTC calendar day used to key one readiness score per user."""
    moment = moment or datetime.now(timezone.utc)
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=timezone.utc)
    return moment.astimezone(timezone.utc).date().isoformat()


def _coerce_day(value: Any) -> str:
    """Accept the several shapes a stored or submitted date arrives in."""
    if isinstance(value, datetime):
        return readiness_day(value)
    if isinstance(value, date_type):
        return value.isoformat()
    if isinstance(value, str) and value:
        try:
            return readiness_day(datetime.fromisoformat(value.replace("Z", "+00:00")))
        except ValueError:
            return value[:10]
    return readiness_day()


class MongoDB:
    def __init__(self) -> None:
        self.client: AsyncIOMotorClient | None = None
        self.db: AsyncIOMotorDatabase | None = None
        self.degraded_indexes: list[str] = []

    async def connect(self, uri: str) -> None:
        self.client = AsyncIOMotorClient(uri, serverSelectionTimeoutMS=3000)
        await self.client.admin.command("ping")
        default_database = self.client.get_default_database()
        self.db = (
            default_database
            if default_database is not None
            else self.client["neurofit"]
        )
        self.degraded_indexes = []
        await self.ensure_indexes()

    async def ensure_indexes(self) -> None:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        await self._ensure_index(
            "workout_sessions", [("userId", 1), ("startTime", -1)],
            name="userId_1_startTime_-1",
        )
        # One stored session per (id, userId). save_workout_session already
        # replaces on exactly this filter; the constraint stops concurrent
        # upserts from racing a second copy into the collection.
        await self._ensure_index(
            "workout_sessions", [("id", 1), ("userId", 1)],
            name="id_1_userId_1", unique=True,
        )
        # One readiness score per user per UTC day. Keyed on the "day" string so
        # the key is stable; the earlier key included microseconds, so every
        # write inserted instead of updating.
        await self._ensure_index(
            "readiness_scores", [("user_id", 1), ("day", -1)],
            name="user_id_1_day_-1", unique=True,
        )
        await self._ensure_index(
            "readiness_scores", [("user_id", 1), ("date", -1)],
            name="user_id_1_date_-1",
        )
        await self._ensure_index(
            "privacy_consents", [("uid", 1)], name="uid_1", unique=True,
        )
        await self._ensure_index(
            "readiness_rate_limits", [("expires_at", 1)],
            name="expires_at_1", expireAfterSeconds=0,
        )
        await self._ensure_index(
            "training_operations", [("uid", 1), ("id", 1)],
            name="uid_1_id_1", unique=True,
        )
        await self._ensure_index(
            "training_operations", [("uid", 1), ("_id", 1)], name="uid_1__id_1",
        )

    async def _ensure_index(
        self, collection: str, keys: list[tuple[str, int]], *,
        name: str, unique: bool = False, **options: Any,
    ) -> None:
        """Create an index, replacing an existing definition that differs.

        A unique index cannot be built over a collection that already holds
        duplicates. Rather than aborting startup, the index is then created
        without the constraint and recorded in ``degraded_indexes`` so that
        /health reports it and an operator can clean the data deliberately.
        """
        target = self.db[collection]
        for attempt in (1, 2):
            try:
                await target.create_index(keys, name=name, unique=unique, **options)
                return
            except (DuplicateKeyError, OperationFailure) as error:
                code = getattr(error, "code", None)
                if unique and (isinstance(error, DuplicateKeyError) or code == 11000):
                    logger.error(
                        "Cannot enforce uniqueness on %s.%s because the "
                        "collection already holds duplicates. Creating it "
                        "without the constraint; clean the data, then restart.",
                        collection, name,
                    )
                    self.degraded_indexes.append(f"{collection}.{name}")
                    await target.create_index(keys, name=name, **options)
                    return
                if attempt == 2 or code not in _INDEX_OPTIONS_CONFLICT:
                    raise
                logger.warning(
                    "Replacing index %s.%s: stored options differ from the "
                    "definition this build expects", collection, name,
                )
                await target.drop_index(name)

    async def disconnect(self) -> None:
        if self.client is not None:
            self.client.close()
        self.client = None
        self.db = None
        self.degraded_indexes = []

    async def save_workout_session(self, session: dict[str, Any]) -> bool:
        """Store a session. Returns True when it created a new one."""
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        session["updated_at"] = datetime.now(timezone.utc).isoformat()
        result = await self.db.workout_sessions.replace_one(
            {"id": session["id"], "userId": session["userId"]}, session, upsert=True
        )
        return result.upserted_id is not None

    async def get_workout_history(
        self, user_id: str, limit: int = 100, offset: int = 0
    ) -> list[dict]:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        cursor = self.db.workout_sessions.find(
            {"userId": user_id}, {"_id": 0}
        ).sort("startTime", -1).skip(offset).limit(limit)
        return await cursor.to_list(length=limit)

    async def save_readiness_score(self, user_id: str, score: dict[str, Any]) -> None:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        score["user_id"] = user_id
        score["day"] = _coerce_day(score.get("day") or score.get("date"))
        await self.db.readiness_scores.replace_one(
            {"user_id": user_id, "day": score["day"]}, score, upsert=True
        )

    async def get_readiness_history(self, user_id: str, limit: int = 30) -> list[dict]:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        cursor = self.db.readiness_scores.find(
            {"user_id": user_id}, {"_id": 0}
        ).sort("date", -1).limit(limit)
        return await cursor.to_list(length=limit)


mongodb = MongoDB()
