"""DB-1: index creation must survive a definition that already exists.

MongoDB refuses to create an index whose name exists with different options,
and refuses a unique index over a collection that already holds duplicates.
Both used to raise out of startup and stop the API from booting at all.
"""
import asyncio
import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock

from pymongo.errors import DuplicateKeyError, OperationFailure

from app.database.mongodb import MongoDB


def collection(create_index):
    return SimpleNamespace(create_index=create_index, drop_index=AsyncMock())


class EnsureIndexTests(unittest.TestCase):
    def database_with(self, create_index):
        store = MongoDB()
        target = collection(create_index)
        store.db = {"readiness_scores": target}
        return store, target

    def test_conflicting_definition_is_dropped_and_rebuilt(self):
        calls = []

        async def create_index(keys, **options):
            calls.append(options)
            if len(calls) == 1:
                raise OperationFailure("same name, different options", code=85)

        store, target = self.database_with(AsyncMock(side_effect=create_index))
        asyncio.run(store._ensure_index(
            "readiness_scores", [("user_id", 1)], name="user_id_1", unique=True))

        target.drop_index.assert_awaited_once_with("user_id_1")
        self.assertEqual(len(calls), 2)
        self.assertTrue(calls[1]["unique"])
        self.assertEqual(store.degraded_indexes, [])

    def test_existing_duplicates_downgrade_instead_of_aborting_startup(self):
        calls = []

        async def create_index(keys, **options):
            calls.append(options)
            if options.get("unique"):
                raise DuplicateKeyError("duplicate key")

        store, _ = self.database_with(AsyncMock(side_effect=create_index))
        asyncio.run(store._ensure_index(
            "readiness_scores", [("user_id", 1)], name="user_id_1", unique=True))

        # Built without the constraint, and recorded so /health reports it.
        self.assertFalse(calls[-1].get("unique", False))
        self.assertEqual(store.degraded_indexes, ["readiness_scores.user_id_1"])

    def test_unrelated_failures_still_propagate(self):
        store, _ = self.database_with(
            AsyncMock(side_effect=OperationFailure("not authorised", code=13)))
        with self.assertRaises(OperationFailure):
            asyncio.run(store._ensure_index(
                "readiness_scores", [("user_id", 1)], name="user_id_1"))

    def test_duplicates_on_a_non_unique_index_are_not_swallowed(self):
        store, _ = self.database_with(AsyncMock(side_effect=DuplicateKeyError("boom")))
        with self.assertRaises(DuplicateKeyError):
            asyncio.run(store._ensure_index(
                "readiness_scores", [("user_id", 1)], name="user_id_1"))


class SessionCreationTests(unittest.TestCase):
    def test_save_reports_whether_it_created_a_session(self):
        store = MongoDB()
        replace = AsyncMock(return_value=SimpleNamespace(upserted_id="new"))
        store.db = SimpleNamespace(workout_sessions=SimpleNamespace(replace_one=replace))
        session = {"id": "s1", "userId": "alice"}
        self.assertTrue(asyncio.run(store.save_workout_session(session)))

        replace.return_value = SimpleNamespace(upserted_id=None)
        self.assertFalse(asyncio.run(store.save_workout_session(session)))


if __name__ == "__main__":
    unittest.main()
