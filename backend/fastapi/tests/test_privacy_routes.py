import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, MagicMock, patch

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.database.mongodb import mongodb
from app.database.postgres import postgres
from app.routers import users
from app.routers.training import identity


class PrivacyRouteTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(users.router)
        self.client = TestClient(self.app)
        self.consent = SimpleNamespace(
            find_one=AsyncMock(return_value=None),
            replace_one=AsyncMock(),
            delete_many=AsyncMock(),
            find=MagicMock(),
        )
        self.workouts = SimpleNamespace(delete_many=AsyncMock(), find=MagicMock())
        class Database(dict):
            def __getattr__(self, name):
                return self[name]

        self.db = Database(
            privacy_consents=self.consent,
            workouts=self.workouts,
            list_collection_names=AsyncMock(return_value=["privacy_consents", "workouts"]),
        )
        mongo_patch = patch.object(mongodb, "db", self.db)
        postgres_patch = patch.object(postgres, "pool", object())
        self.addCleanup(mongo_patch.stop)
        self.addCleanup(postgres_patch.stop)
        mongo_patch.start()
        postgres_patch.start()

    def sign_in(self):
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}

    def test_privacy_routes_require_authentication(self):
        paths = ["/api/users/me/privacy-consent", "/api/users/me/export"]
        for path in paths:
            self.assertEqual(self.client.get(path).status_code, 401)
        self.assertEqual(self.client.put(paths[0], json={
            "policy_version": users.PRIVACY_POLICY_VERSION,
            "health_data_processing": True,
        }).status_code, 401)
        self.assertEqual(self.client.delete("/api/users/me").status_code, 401)
        self.consent.replace_one.assert_not_awaited()

    def test_consent_is_scoped_and_requires_current_policy_version(self):
        self.sign_in()
        payload = {"policy_version": users.PRIVACY_POLICY_VERSION,
                   "health_data_processing": True}
        self.assertEqual(self.client.put("/api/users/me/privacy-consent",
                                         json={**payload, "policy_version": "old"}).status_code, 409)
        self.consent.replace_one.assert_not_awaited()
        response = self.client.put("/api/users/me/privacy-consent", json=payload)
        self.assertEqual(response.status_code, 200)
        self.assertTrue(response.json()["health_data_processing"])
        query, document = self.consent.replace_one.call_args.args
        self.assertEqual(query, {"uid": "alice"})
        self.assertEqual(document["uid"], "alice")

    def test_export_queries_only_the_signed_in_account(self):
        self.sign_in()
        cursor = SimpleNamespace(to_list=AsyncMock(return_value=[{"uid": "alice", "value": 1}]))
        self.consent.find.return_value = cursor
        self.workouts.find.return_value = cursor
        with patch.object(postgres, "get_profile", new=AsyncMock(return_value={"id": "alice"})):
            response = self.client.get("/api/users/me/export")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["account_id"], "alice")
        for collection in (self.consent, self.workouts):
            query = collection.find.call_args.args[0]
            self.assertEqual(query["$or"], [
                {"uid": "alice"}, {"user_id": "alice"}, {"userId": "alice"}
            ])

    def test_delete_scopes_all_collections_and_profile(self):
        self.sign_in()
        with patch.object(postgres, "delete_profile", new=AsyncMock()) as delete_profile, \
             patch("firebase_admin.get_app", return_value=object()), \
             patch("firebase_admin.auth.delete_user") as delete_user:
            response = self.client.delete("/api/users/me")
        self.assertEqual(response.status_code, 200)
        self.assertTrue(response.json()["deleted"])
        delete_profile.assert_awaited_once_with("alice")
        delete_user.assert_called_once_with("alice")
        for collection in (self.consent, self.workouts):
            query = collection.delete_many.call_args.args[0]
            self.assertEqual(query["$or"], [
                {"uid": "alice"}, {"user_id": "alice"}, {"userId": "alice"}
            ])


if __name__ == "__main__":
    unittest.main()
