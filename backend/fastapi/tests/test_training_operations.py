import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

from fastapi import FastAPI
from fastapi.testclient import TestClient
from app.database.mongodb import mongodb
from app.routers import training


class TrainingOperationTests(unittest.TestCase):
    def setUp(self):
        app = FastAPI()
        app.include_router(training.router)
        app.dependency_overrides[training.identity] = lambda: {"uid": "alice"}
        self.client = TestClient(app)

    def test_form_history_event_is_a_syncable_user_scoped_operation(self):
        operations = SimpleNamespace(
            create_index=AsyncMock(),
            update_one=AsyncMock(return_value=SimpleNamespace(upserted_id=None)),
        )
        database = SimpleNamespace(
            training_operations=operations,
            training_audit=SimpleNamespace(insert_one=AsyncMock()),
        )
        body = {
            "operations": [{
                "id": "event-1",
                "entity": "event-1",
                "kind": "form_event",
                "clock": 1,
                "device": "phone-1",
                "fields": {
                    "exerciseName": "Squat",
                    "issue": "Knees caving inward",
                    "correction": "Track knees over toes.",
                    "severity": "warning",
                },
            }]
        }
        with patch.object(mongodb, "db", database):
            response = self.client.post("/api/training/sync", json=body)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["accepted"], ["event-1"])
        query, update = operations.update_one.call_args.args
        self.assertEqual(query["uid"], "alice")
        self.assertEqual(update["$setOnInsert"]["uid"], "alice")
        self.assertEqual(update["$setOnInsert"]["kind"], "form_event")

    def test_unknown_operation_kind_is_rejected(self):
        response = self.client.post("/api/training/sync", json={
            "operations": [{
                "id": "event-1",
                "entity": "event-1",
                "kind": "untrusted_kind",
                "clock": 1,
                "device": "phone-1",
                "fields": {},
            }]
        })
        self.assertEqual(response.status_code, 422)

    def test_same_operation_id_is_scoped_to_each_authenticated_account(self):
        operations = SimpleNamespace(
            create_index=AsyncMock(),
            update_one=AsyncMock(return_value=SimpleNamespace(upserted_id="new")),
        )
        database = SimpleNamespace(
            training_operations=operations,
            training_audit=SimpleNamespace(insert_one=AsyncMock()),
        )
        body = {"operations": [{
            "id": "shared-device-id",
            "entity": "session-1",
            "kind": "session",
            "clock": 1,
            "device": "phone-1",
            "fields": {"finished": True},
        }]}
        other_app = FastAPI()
        other_app.include_router(training.router)
        other_app.dependency_overrides[training.identity] = lambda: {"uid": "bob"}

        with patch.object(mongodb, "db", database):
            alice_response = self.client.post("/api/training/sync", json=body)
            bob_response = TestClient(other_app).post("/api/training/sync", json=body)

        self.assertEqual(alice_response.status_code, 200)
        self.assertEqual(bob_response.status_code, 200)
        self.assertEqual(operations.update_one.call_args_list[0].args[0],
                         {"uid": "alice", "id": "shared-device-id"})
        self.assertEqual(operations.update_one.call_args_list[1].args[0],
                         {"uid": "bob", "id": "shared-device-id"})


if __name__ == "__main__":
    unittest.main()
