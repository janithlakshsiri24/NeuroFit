"""API-level lifecycle tests backed by small in-memory adapters."""
import unittest
from copy import deepcopy
from datetime import datetime, timezone
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

from bson import ObjectId
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.database.mongodb import mongodb
from app.database.postgres import postgres
from main import health_check
from app.routers import guidance, readiness, training, users


class _Cursor:
    def __init__(self, rows):
        self.rows = list(rows)

    def sort(self, _field, _direction=1):
        return self

    def skip(self, count):
        self.rows = self.rows[count:]
        return self

    def limit(self, count):
        self.rows = self.rows[:count]
        return self

    async def to_list(self, length=None):
        return self.rows if length is None else self.rows[:length]


class _MemoryCollection:
    def __init__(self, seed=None):
        self.rows = []
        self.seed = seed
        self.counts = {}

    async def find_one(self, query):
        if self.seed is not None:
            return deepcopy(self.seed)
        return next((deepcopy(row) for row in self.rows
                     if all(row.get(k) == v for k, v in query.items())), None)

    async def find_one_and_update(self, query, update, **_kwargs):
        key = query["_id"]
        self.counts[key] = self.counts.get(key, 0) + update["$inc"]["count"]
        return {"count": self.counts[key]}

    async def replace_one(self, query, document, upsert=False):
        existing = next((i for i, row in enumerate(self.rows)
                         if all(row.get(k) == v for k, v in query.items())), None)
        saved = deepcopy(document)
        if existing is None:
            if upsert:
                saved.setdefault("_id", ObjectId())
                self.rows.append(saved)
        else:
            saved.setdefault("_id", self.rows[existing].get("_id", ObjectId()))
            self.rows[existing] = saved

    async def update_one(self, query, update, upsert=False):
        existing = next((row for row in self.rows
                         if all(row.get(k) == v for k, v in query.items())), None)
        if existing is not None:
            return SimpleNamespace(upserted_id=None)
        if upsert:
            document = deepcopy(update["$setOnInsert"])
            document.setdefault("_id", ObjectId())
            self.rows.append(document)
            return SimpleNamespace(upserted_id=document["_id"])
        return SimpleNamespace(upserted_id=None)

    async def insert_one(self, document):
        self.rows.append(deepcopy(document))

    def find(self, query, projection=None):
        rows = [deepcopy(row) for row in self.rows
                if all(row.get(k) == v for k, v in query.items()
                       if k != "_id")]
        if projection and projection.get("_id") == 0:
            for row in rows:
                row.pop("_id", None)
        return _Cursor(rows)


class ApiFlowEndToEndTests(unittest.TestCase):
    def setUp(self):
        self.consent = _MemoryCollection({
            "uid": "alice", "health_data_processing": True,
        })
        self.assignments = _MemoryCollection({
            "_id": "squat knees caving inward exercise proper form tutorial",
            "result": {"videos": [{"videoId": "video-123", "title": "Squat form"}],
                       "status": "ready"},
        })
        self.database = SimpleNamespace(
            readiness_rate_limits=_MemoryCollection(),
            privacy_consents=self.consent,
            readiness_scores=_MemoryCollection(),
            workout_sessions=_MemoryCollection(),
            training_operations=_MemoryCollection(),
            training_audit=_MemoryCollection(),
            tutorial_assignments=self.assignments,
        )
        self.app = FastAPI()
        self.app.include_router(readiness.router)
        self.app.include_router(users.router)
        self.app.include_router(training.router)
        self.app.include_router(guidance.router)
        self.app.add_api_route("/health", health_check, methods=["GET"])
        self.app.dependency_overrides[training.identity] = lambda: {
            "uid": "alice", "email": "alice@example.test",
        }
        self.client = TestClient(self.app)

        self.profile = {
            "id": "alice", "email": "alice@example.test",
            "display_name": "Alice", "age": 30, "gender": "",
            "height_cm": 170, "weight_kg": 65,
            "fitness_goal": "general_fitness", "workout_days_per_week": 3,
            "activity_level": "moderate", "experience_level": "beginner",
            "onboarding_complete": True,
            "created_at": datetime(2026, 1, 1, tzinfo=timezone.utc),
        }

        async def save_profile(record):
            self.profile = deepcopy(record)
            return deepcopy(record)

        self.save_profile = AsyncMock(side_effect=save_profile)
        self.get_profile = AsyncMock(side_effect=lambda _uid: deepcopy(self.profile))
        self.patches = [
            patch.object(mongodb, "db", self.database),
            patch.object(postgres, "pool", object()),
            patch.object(postgres, "save_profile", self.save_profile),
            patch.object(postgres, "get_profile", self.get_profile),
        ]
        for item in self.patches:
            item.start()
            self.addCleanup(item.stop)

    def test_health_endpoint_reports_connected_dependencies(self):
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {
            "status": "healthy", "service": "neurofit-api",
            "postgresql": True, "mongodb": True,
        })

    def test_profile_update_then_read_uses_authenticated_profile(self):
        payload = {
            "id": "alice", "email": "unverified@example.test",
            "displayName": "Alice N", "age": 31, "createdAt": "2026-01-01T00:00:00Z",
        }
        updated = self.client.put("/api/users/profile", json=payload)
        self.assertEqual(updated.status_code, 200, updated.text)
        self.assertEqual(updated.json()["display_name"], "Alice N")
        self.assertEqual(updated.json()["email"], "alice@example.test")
        read = self.client.get("/api/users/alice/profile")
        self.assertEqual(read.status_code, 200, read.text)
        self.assertEqual(read.json()["display_name"], "Alice N")
        self.save_profile.assert_awaited_once()
        self.get_profile.assert_awaited_once_with("alice")

    def test_readiness_submission_is_persisted_and_returned_in_progress_history(self):
        response = self.client.post("/api/readiness/score", json={
            "hrv_ms": 70, "resting_hr": 60, "sleep_hours": 8,
        })
        self.assertEqual(response.status_code, 200, response.text)
        self.assertIsNotNone(response.json()["score"])
        self.assertEqual(len(self.database.readiness_scores.rows), 1)
        history = self.client.get("/api/users/alice/progress")
        self.assertEqual(history.status_code, 200, history.text)
        self.assertEqual(len(history.json()["readiness"]), 1)
        self.assertEqual(history.json()["readiness"][0]["score"], response.json()["score"])

    def test_training_sync_is_idempotent_and_first_write_wins_conflicts(self):
        def operation(note):
            return {"id": "op-1", "entity": "session-1", "kind": "session",
                    "clock": 1, "device": "phone-1",
                    "fields": {"note": note}, "base": {}}

        first = self.client.post("/api/training/sync",
                                 json={"operations": [operation("original")]})
        retry = self.client.post("/api/training/sync",
                                 json={"operations": [operation("original")]})
        conflict = self.client.post("/api/training/sync",
                                    json={"operations": [operation("changed")]})
        self.assertEqual(first.status_code, 200, first.text)
        self.assertEqual(retry.json()["accepted"], ["op-1"])
        self.assertEqual(conflict.json()["accepted"], ["op-1"])
        stored = self.database.training_operations.rows
        self.assertEqual(len(stored), 1)
        self.assertEqual(stored[0]["fields"]["note"], "original")
        pulled = self.client.get("/api/training/sync")
        self.assertEqual(pulled.status_code, 200, pulled.text)
        self.assertEqual(pulled.json()["operations"][0]["fields"]["note"], "original")

    def test_guidance_returns_saved_video_assignment_without_external_api(self):
        response = self.client.get(
            "/api/guidance/videos?exercise=squat&issue=knees%20caving%20inward")
        self.assertEqual(response.status_code, 200, response.text)
        self.assertEqual(response.json()["videos"][0]["videoId"], "video-123")
        self.assertEqual(response.json()["status"], "ready")


if __name__ == "__main__":
    unittest.main()
