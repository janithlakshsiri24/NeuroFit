import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch
from fastapi import FastAPI
from fastapi.testclient import TestClient
from app.routers import workout, readiness
from app.routers.training import identity
from app.database.mongodb import mongodb, MongoDB


class WriteOwnershipTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(workout.router)
        self.app.include_router(readiness.router)
        self.client = TestClient(self.app)
        self.session = dict(id="shared-id", userId="alice", workoutPlanId="plan",
                            startTime="2026-12-11T10:00:00")
        self.biometrics = dict(hrv_ms=70, resting_hr=60, sleep_hours=8, stress_level=0)
        self.collection = SimpleNamespace(replace_one=AsyncMock())
        self.consents = SimpleNamespace(
            find_one=AsyncMock(return_value={"health_data_processing": True})
        )
        self.rate_limits = SimpleNamespace(
            find_one_and_update=AsyncMock(return_value={"count": 1})
        )
        self.database = SimpleNamespace(workout_sessions=self.collection,
                                        readiness_scores=self.collection,
                                        privacy_consents=self.consents,
                                        readiness_rate_limits=self.rate_limits)
        self.patch = patch.object(mongodb, "db", self.database)
        self.patch.start()
        self.addCleanup(self.patch.stop)

    def sign_in(self):
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}

    def test_anonymous_writes_rejected(self):
        for method, path, body in [
            ("POST", "/api/workout/session", self.session),
            ("PUT", "/api/workout/session/shared-id", self.session),
            ("POST", "/api/readiness/score", self.biometrics),
        ]:
            self.assertEqual(self.client.request(method, path, json=body).status_code, 401)
        self.collection.replace_one.assert_not_awaited()

    def test_cross_account_writes_rejected(self):
        self.sign_in()
        for method, path in [("POST", "/api/workout/session"),
                             ("PUT", "/api/workout/session/shared-id")]:
            response = self.client.request(method, path, json={**self.session, "userId": "bob"})
            self.assertEqual(response.status_code, 403)
        self.assertEqual(self.client.post("/api/readiness/score?user_id=bob",
                                         json=self.biometrics).status_code, 403)
        self.collection.replace_one.assert_not_awaited()

    def test_own_workout_writes_are_scoped_atomically(self):
        self.sign_in()
        for method, path, status in [("POST", "/api/workout/session", 201),
                                     ("PUT", "/api/workout/session/shared-id", 200)]:
            self.assertEqual(self.client.request(method, path, json=self.session).status_code, status)
            query, document = self.collection.replace_one.call_args.args
            self.assertEqual(query, {"id": "shared-id", "userId": "alice"})
            self.assertEqual(document["userId"], "alice")

    def test_readiness_uses_authenticated_owner(self):
        self.sign_in()
        for suffix in ["", "?user_id=alice"]:
            self.assertEqual(self.client.post("/api/readiness/score" + suffix,
                                             json=self.biometrics).status_code, 200)
            query, document = self.collection.replace_one.call_args.args
            self.assertEqual(query["user_id"], "alice")
            self.assertEqual(document["user_id"], "alice")

    def test_mismatched_session_id_rejected(self):
        self.sign_in()
        self.assertEqual(self.client.put("/api/workout/session/other",
                                         json=self.session).status_code, 400)
        self.collection.replace_one.assert_not_awaited()


if __name__ == "__main__":
    unittest.main()
