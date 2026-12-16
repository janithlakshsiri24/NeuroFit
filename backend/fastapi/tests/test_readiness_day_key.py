"""BE-1/DB-1: one readiness score per user per UTC day.

The stored key used to be the full timestamp, including microseconds, so an
"upsert" never matched an existing document and every calculation inserted a
new row. These tests pin the canonical day key and its tolerance for the
several date shapes that reach it.
"""
import asyncio
import unittest
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from unittest.mock import AsyncMock, patch

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.database.mongodb import MongoDB, _coerce_day, readiness_day
from app.routers import readiness
from app.routers.training import identity


class ReadinessDayKeyTests(unittest.TestCase):
    def test_same_day_different_times_share_one_key(self):
        morning = datetime(2026, 12, 16, 0, 0, 1, 500, tzinfo=timezone.utc)
        night = datetime(2026, 12, 16, 23, 59, 59, 999, tzinfo=timezone.utc)
        self.assertEqual(readiness_day(morning), readiness_day(night))
        self.assertEqual(readiness_day(morning), "2026-12-16")

    def test_adjacent_days_differ(self):
        day = datetime(2026, 12, 16, 12, 0, tzinfo=timezone.utc)
        self.assertNotEqual(readiness_day(day), readiness_day(day + timedelta(days=1)))

    def test_local_time_is_converted_to_utc_day(self):
        # 23:30 on the 16th in UTC+13 is still the 16th at 10:30 UTC.
        local = datetime(2026, 12, 16, 23, 30, tzinfo=timezone(timedelta(hours=13)))
        self.assertEqual(readiness_day(local), "2026-12-16")

    def test_naive_timestamps_are_read_as_utc(self):
        naive = datetime(2026, 12, 16, 8, 0)
        self.assertEqual(readiness_day(naive), "2026-12-16")

    def test_coerce_accepts_the_shapes_a_stored_date_arrives_in(self):
        for value in [
            datetime(2026, 12, 16, 8, 0, tzinfo=timezone.utc),
            "2026-12-16T08:00:00+00:00",
            "2026-12-16T08:00:00Z",
            "2026-12-16",
        ]:
            self.assertEqual(_coerce_day(value), "2026-12-16", msg=repr(value))

    def test_unparsable_date_does_not_raise(self):
        # Falls back to the leading date-shaped characters rather than failing
        # the write; nothing downstream can repair a value this malformed.
        self.assertEqual(_coerce_day("not-a-date-at-all"), "not-a-date")
        self.assertEqual(_coerce_day(""), readiness_day())
        self.assertEqual(_coerce_day(None), readiness_day())


class SaveReadinessKeyTests(unittest.TestCase):
    def test_save_keys_on_day_not_timestamp(self):
        database = MongoDB()
        replace = AsyncMock()
        database.db = SimpleNamespace(readiness_scores=SimpleNamespace(replace_one=replace))
        asyncio.run(database.save_readiness_score(
            "alice", {"date": "2026-12-16T08:00:00+00:00", "score": 70}
        ))
        query, document = replace.call_args.args
        self.assertEqual(query, {"user_id": "alice", "day": "2026-12-16"})
        self.assertEqual(document["day"], "2026-12-16")


class ReadinessResponseTests(unittest.TestCase):
    def setUp(self):
        self.app = FastAPI()
        self.app.include_router(readiness.router)
        self.app.dependency_overrides[identity] = lambda: {"uid": "alice"}
        self.client = TestClient(self.app)
        self.replace = AsyncMock()
        database = SimpleNamespace(
            readiness_scores=SimpleNamespace(replace_one=self.replace),
            privacy_consents=SimpleNamespace(
                find_one=AsyncMock(return_value={"health_data_processing": True})),
            readiness_rate_limits=SimpleNamespace(
                find_one_and_update=AsyncMock(return_value={"count": 1})),
        )
        patched = patch.object(readiness.mongodb, "db", database)
        patched.start()
        self.addCleanup(patched.stop)

    def test_every_route_returns_a_day(self):
        today = readiness_day()
        body = {"hrv_ms": 70, "resting_hr": 60, "sleep_hours": 8}
        for response in [
            self.client.post("/api/readiness/calculate", json=body),
            self.client.get("/api/readiness/score?hrv=70"),
            self.client.post("/api/readiness/score", json=body),
        ]:
            self.assertEqual(response.status_code, 200, response.text)
            self.assertEqual(response.json()["day"], today)

    def test_repeated_saves_target_the_same_document(self):
        body = {"hrv_ms": 70, "resting_hr": 60, "sleep_hours": 8}
        for _ in range(3):
            self.assertEqual(
                self.client.post("/api/readiness/score", json=body).status_code, 200)
        keys = {call.args[0]["day"] for call in self.replace.call_args_list}
        self.assertEqual(len(keys), 1)
        self.assertEqual(self.replace.await_count, 3)

    def test_impossible_biometrics_are_rejected(self):
        for body in [
            {"resting_hr": 2000},
            {"sleep_hours": -4},
            {"hrv_ms": 100000},
            {"stress_level": 500},
        ]:
            response = self.client.post("/api/readiness/calculate", json=body)
            self.assertEqual(response.status_code, 422, f"{body} -> {response.text}")
        self.replace.assert_not_awaited()

    def test_out_of_range_query_values_are_rejected(self):
        self.assertEqual(self.client.get("/api/readiness/score?sleep=99").status_code, 422)


if __name__ == "__main__":
    unittest.main()
