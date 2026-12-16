"""SEC-1: the coach must not leak a key, nor invent a readiness score.

The chat route used to accept any http:// endpoint while sending the provider
API key, swallow every error silently, and read a readiness of 0 as "missing"
and replace it with 75 - the one case where saying "train hard" is most wrong.
"""
import os
import unittest
from unittest.mock import patch

from fastapi import HTTPException

from app.routers.training import (
    CoachChatPayload,
    assert_transport_is_safe,
    coach_endpoint,
    offline_coach_reply,
)


class TransportTests(unittest.TestCase):
    def test_plain_http_with_a_key_is_refused(self):
        with self.assertRaises(HTTPException) as caught:
            assert_transport_is_safe("http://ai.example.com/v1", "secret-key")
        self.assertEqual(caught.exception.status_code, 503)

    def test_plain_http_without_a_key_is_still_refused(self):
        with self.assertRaises(HTTPException):
            assert_transport_is_safe("http://ai.example.com/v1", None)

    def test_https_with_a_key_is_allowed(self):
        assert_transport_is_safe("https://ai.example.com/v1", "secret-key")

    def test_https_without_a_key_is_refused(self):
        with self.assertRaises(HTTPException):
            assert_transport_is_safe("https://ai.example.com/v1", None)

    def test_loopback_is_allowed_without_a_key(self):
        for endpoint in ["http://127.0.0.1:11434/v1",
                         "http://localhost:11434/v1",
                         "http://[::1]:11434/v1"]:
            assert_transport_is_safe(endpoint, None)

    def test_a_host_merely_starting_with_localhost_is_not_loopback(self):
        with self.assertRaises(HTTPException):
            assert_transport_is_safe("http://localhost.attacker.example/v1", "key")

    def test_default_endpoint_is_loopback(self):
        with patch.dict(os.environ, {}, clear=False):
            os.environ.pop("COACH_BASE_URL", None)
            self.assertTrue(coach_endpoint().startswith("http://127.0.0.1:"))


class OfflineReplyTests(unittest.TestCase):
    def reply(self, **kwargs):
        payload = CoachChatPayload(message=kwargs.pop("message", "how should I train?"), **kwargs)
        known = payload.readiness_score is not None
        return offline_coach_reply(payload, known)["reply"]

    def test_zero_readiness_is_reported_not_replaced(self):
        reply = self.reply(readiness_score=0)
        self.assertIn("0/100", reply)
        self.assertNotIn("75", reply)

    def test_absent_readiness_is_not_invented(self):
        reply = self.reply()
        self.assertNotIn("75", reply)
        self.assertIn("No readiness score", reply)

    def test_offline_replies_say_they_are_offline(self):
        self.assertIn("Offline guidance", self.reply(readiness_score=60))

    def test_offline_replies_do_not_prescribe_loads(self):
        for message in ["squat depth", "what is my readiness", "anything else"]:
            reply = self.reply(message=message, readiness_score=85)
            self.assertNotIn("1RM", reply)

    def test_prompt_inputs_are_bounded(self):
        from pydantic import ValidationError
        for payload in [
            {"message": "hi", "readiness_score": 900},
            {"message": "hi", "readiness_score": -5},
            {"message": "hi", "fitness_goal": "x" * 500},
            {"message": ""},
        ]:
            with self.assertRaises(ValidationError, msg=payload):
                CoachChatPayload(**payload)


if __name__ == "__main__":
    unittest.main()
