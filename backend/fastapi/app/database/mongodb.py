from datetime import datetime, timezone
from typing import Any

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase


class MongoDB:
    def __init__(self) -> None:
        self.client: AsyncIOMotorClient | None = None
        self.db: AsyncIOMotorDatabase | None = None

    async def connect(self, uri: str) -> None:
        self.client = AsyncIOMotorClient(uri, serverSelectionTimeoutMS=3000)
        await self.client.admin.command("ping")
        default_database = self.client.get_default_database()
        self.db = (
            default_database
            if default_database is not None
            else self.client["neurofit"]
        )
        await self.db.workout_sessions.create_index(
            [("userId", 1), ("startTime", -1)]
        )
        await self.db.readiness_scores.create_index(
            [("user_id", 1), ("date", -1)]
        )
        await self.db.privacy_consents.create_index("uid", unique=True)
        await self.db.readiness_rate_limits.create_index(
            "expires_at", expireAfterSeconds=0
        )

    async def disconnect(self) -> None:
        if self.client is not None:
            self.client.close()
        self.client = None
        self.db = None

    async def save_workout_session(self, session: dict[str, Any]) -> None:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        session["updated_at"] = datetime.now(timezone.utc).isoformat()
        await self.db.workout_sessions.replace_one(
            {"id": session["id"], "userId": session["userId"]}, session, upsert=True
        )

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
        await self.db.readiness_scores.replace_one(
            {"user_id": user_id, "date": score["date"]}, score, upsert=True
        )

    async def get_readiness_history(self, user_id: str, limit: int = 30) -> list[dict]:
        if self.db is None:
            raise RuntimeError("MongoDB is not connected")
        cursor = self.db.readiness_scores.find(
            {"user_id": user_id}, {"_id": 0}
        ).sort("date", -1).limit(limit)
        return await cursor.to_list(length=limit)


mongodb = MongoDB()
