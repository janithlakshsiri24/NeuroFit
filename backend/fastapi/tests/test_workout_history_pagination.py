import unittest
from unittest.mock import AsyncMock, patch

from fastapi import HTTPException

from app.database.mongodb import mongodb
from app.routers import users


class WorkoutHistoryPaginationTests(unittest.IsolatedAsyncioTestCase):
    async def test_history_supports_bounded_pages_for_migration(self):
        with patch.object(mongodb, "db", object()), patch.object(
            mongodb, "get_workout_history", new=AsyncMock(return_value=[]),
        ) as fetch:
            response = await users.get_workout_history(
                "alice", offset=500, limit=250, user={"uid": "alice"}
            )

        self.assertEqual(response, [])
        fetch.assert_awaited_once_with("alice", limit=250, offset=500)

    async def test_history_pagination_remains_account_scoped(self):
        with self.assertRaises(HTTPException) as raised:
            await users.get_workout_history(
                "bob", offset=500, limit=250, user={"uid": "alice"}
            )
        self.assertEqual(raised.exception.status_code, 403)


if __name__ == "__main__":
    unittest.main()
