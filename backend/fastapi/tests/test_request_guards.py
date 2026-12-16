"""SEC-2/SEC-3/BE-3/BE-4: route guards, headers and batch atomicity."""
import json
import os
import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.routers import guidance, training
from app.routers.training import identity


class GuidanceAuthTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(guidance.router)
        self.client = TestClient(self.app)
        self.limits = SimpleNamespace(find_one_and_update=AsyncMock(return_value={"count": 1}))
        self.assignments = SimpleNamespace(find_one=AsyncMock(return_value=None),
                                           replace_one=AsyncMock())
        database = SimpleNamespace(readiness_rate_limits=self.limits,
                                   tutorial_assignments=self.assignments)
        patched = patch.object(guidance.mongodb, "db", database)
        patched.start()
        self.addCleanup(patched.stop)

    def test_anonymous_search_is_rejected(self):
        response = self.client.get("/api/guidance/videos?exercise=squat")
        self.assertEqual(response.status_code, 401)
        # No quota spent and nothing written for an unauthenticated caller.
        self.assignments.find_one.assert_not_awaited()
        self.assignments.replace_one.assert_not_awaited()

    def test_signed_in_search_is_rate_limited_per_account(self):
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}
        self.limits.find_one_and_update.return_value = {"count": 99}
        response = self.client.get("/api/guidance/videos?exercise=squat")
        self.assertEqual(response.status_code, 429)
        self.assertEqual(self.limits.find_one_and_update.call_args.args[0]["_id"].split(":")[0],
                         "alice")

    def test_signed_in_search_proceeds_within_the_limit(self):
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}
        with patch.dict(os.environ, {"YOUTUBE_API_KEY": ""}):
            response = self.client.get("/api/guidance/videos?exercise=squat")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "not_configured")


class SyncBatchTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(training.router)
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}
        self.client = TestClient(self.app)
        self.operations = SimpleNamespace(
            update_one=AsyncMock(return_value=SimpleNamespace(upserted_id="x")),
            create_index=AsyncMock(),
        )
        database = SimpleNamespace(training_operations=self.operations,
                                   training_audit=SimpleNamespace(insert_one=AsyncMock()))
        patched = patch.object(training.mongodb, "db", database)
        patched.start()
        self.addCleanup(patched.stop)

    @staticmethod
    def operation(identifier, payload="small"):
        return {"id": identifier, "entity": "e1", "kind": "session", "clock": 1,
                "device": "test-device", "fields": {"note": payload}, "base": {}}

    def test_an_oversized_edit_stops_the_whole_batch_before_any_write(self):
        batch = {"operations": [self.operation("first"),
                                self.operation("second", "x" * 300_000)]}
        response = self.client.post("/api/training/sync", json=batch)
        self.assertEqual(response.status_code, 413)
        self.assertIn("second", response.json()["detail"])
        # The first operation must not have been stored: a partial write left
        # the client unable to tell what the server had accepted.
        self.operations.update_one.assert_not_awaited()

    def test_a_valid_batch_is_accepted_in_full(self):
        batch = {"operations": [self.operation("first"), self.operation("second")]}
        response = self.client.post("/api/training/sync", json=batch)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["accepted"], ["first", "second"])
        self.assertEqual(self.operations.update_one.await_count, 2)

    def test_non_serialisable_fields_do_not_crash_the_size_check(self):
        operation = self.operation("first")
        operation["fields"] = {"when": "2026-12-16T00:00:00+00:00"}
        response = self.client.post("/api/training/sync", json={"operations": [operation]})
        self.assertEqual(response.status_code, 200)


class AdminAllowlistTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(training.router)
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}
        self.client = TestClient(self.app)
        database = SimpleNamespace(
            training_audit=SimpleNamespace(find=lambda *a, **k: SimpleNamespace(
                sort=lambda *a, **k: SimpleNamespace(
                    limit=lambda n: SimpleNamespace(to_list=AsyncMock(return_value=[]))))),
            training_operations=SimpleNamespace(distinct=AsyncMock(return_value=[]),
                                                count_documents=AsyncMock(return_value=0)),
        )
        patched = patch.object(training.mongodb, "db", database)
        patched.start()
        self.addCleanup(patched.stop)

    def test_spaces_around_an_allowlisted_uid_are_tolerated(self):
        with patch.dict(os.environ, {"ADMIN_UIDS": " bob , alice "}):
            self.assertEqual(self.client.get("/api/training/admin").status_code, 200)

    def test_a_non_admin_is_refused(self):
        with patch.dict(os.environ, {"ADMIN_UIDS": "bob"}):
            self.assertEqual(self.client.get("/api/training/admin").status_code, 403)

    def test_an_empty_allowlist_admits_nobody(self):
        with patch.dict(os.environ, {"ADMIN_UIDS": " , "}):
            self.assertEqual(self.client.get("/api/training/admin").status_code, 403)


class ResponseGuardTests(unittest.TestCase):
    """main.py middleware: baseline headers and an early size rejection."""

    def setUp(self):
        import main as api
        self.client = TestClient(api.app)

    def test_security_headers_are_present(self):
        response = self.client.get("/health")
        for header in ["X-Content-Type-Options", "X-Frame-Options",
                       "Referrer-Policy", "Content-Security-Policy",
                       "Permissions-Policy"]:
            self.assertIn(header, response.headers, header)

    def test_oversized_declared_body_is_rejected_before_routing(self):
        import main as api
        response = self.client.post(
            "/api/training/sync",
            content=b"{}",
            headers={"Content-Length": str(api.MAX_REQUEST_BYTES + 1),
                     "Content-Type": "application/json"},
        )
        self.assertEqual(response.status_code, 413)

    def test_health_reports_degraded_indexes(self):
        import main as api
        with patch.object(api.mongodb, "degraded_indexes", ["readiness_scores.x"]):
            payload = self.client.get("/health").json()
        self.assertEqual(payload["status"], "degraded")
        self.assertEqual(payload["degraded_indexes"], ["readiness_scores.x"])


if __name__ == "__main__":
    unittest.main()
