import os
import unittest
from unittest.mock import patch

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.routers import form_analysis


class FormAnalysisAuthenticationTests(unittest.TestCase):
    TOKEN = "test-only-internal-service-token-32chars"
    PAYLOAD = {
        "exercise_name": "bodyweight squat",
        "joint_angles": {"knee_angle": 45},
    }

    def setUp(self):
        app = FastAPI()
        app.include_router(form_analysis.router)
        self.client = TestClient(app)

    def test_route_is_disabled_without_a_configured_secret(self):
        with patch.dict(os.environ, {"FORM_ANALYSIS_INTERNAL_TOKEN": ""}):
            response = self.client.post("/api/form/analyze", json=self.PAYLOAD)
        self.assertEqual(response.status_code, 503)

    def test_missing_or_invalid_service_token_is_rejected(self):
        with patch.dict(os.environ, {"FORM_ANALYSIS_INTERNAL_TOKEN": self.TOKEN}):
            missing = self.client.post("/api/form/analyze", json=self.PAYLOAD)
            invalid = self.client.post(
                "/api/form/analyze",
                json=self.PAYLOAD,
                headers={"X-Internal-Service-Token": "wrong-token"},
            )
        self.assertEqual(missing.status_code, 401)
        self.assertEqual(invalid.status_code, 401)

    def test_valid_internal_token_reaches_the_analyzer(self):
        with patch.dict(os.environ, {"FORM_ANALYSIS_INTERNAL_TOKEN": self.TOKEN}):
            response = self.client.post(
                "/api/form/analyze",
                json=self.PAYLOAD,
                headers={"X-Internal-Service-Token": self.TOKEN},
            )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["message"], "Form looks good")

    def test_oversized_form_payload_is_rejected(self):
        with patch.dict(os.environ, {"FORM_ANALYSIS_INTERNAL_TOKEN": self.TOKEN}):
            response = self.client.post(
                "/api/form/analyze",
                json={**self.PAYLOAD, "exercise_name": "x" * 81},
                headers={"X-Internal-Service-Token": self.TOKEN},
            )
        self.assertEqual(response.status_code, 422)


if __name__ == "__main__":
    unittest.main()
