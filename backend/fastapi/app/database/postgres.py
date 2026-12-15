from pathlib import Path
from typing import Optional

import asyncpg


class PostgreSQL:
    def __init__(self) -> None:
        self.pool: Optional[asyncpg.Pool] = None

    async def connect(self, dsn: str) -> None:
        self.pool = await asyncpg.create_pool(dsn, min_size=1, max_size=5)
        schema_path = Path(__file__).resolve().parents[3] / "database" / "postgres" / "init.sql"
        await self.pool.execute(schema_path.read_text(encoding="utf-8"))

    async def disconnect(self) -> None:
        if self.pool is not None:
            await self.pool.close()
            self.pool = None

    async def save_profile(self, profile: dict) -> dict:
        if self.pool is None:
            raise RuntimeError("PostgreSQL is not connected")
        row = await self.pool.fetchrow(
            """
            INSERT INTO users (
                id, email, display_name, age, gender, height_cm, weight_kg,
                fitness_goal, workout_days_per_week, activity_level,
                experience_level, onboarding_complete, created_at, updated_at
            ) VALUES (
                $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12,
                $13::timestamptz, NOW()
            )
            ON CONFLICT (id) DO UPDATE SET
                email = EXCLUDED.email,
                display_name = EXCLUDED.display_name,
                age = EXCLUDED.age,
                gender = EXCLUDED.gender,
                height_cm = EXCLUDED.height_cm,
                weight_kg = EXCLUDED.weight_kg,
                fitness_goal = EXCLUDED.fitness_goal,
                workout_days_per_week = EXCLUDED.workout_days_per_week,
                activity_level = EXCLUDED.activity_level,
                experience_level = EXCLUDED.experience_level,
                onboarding_complete = EXCLUDED.onboarding_complete,
                updated_at = NOW()
            RETURNING *
            """,
            profile["id"], profile["email"], profile["display_name"],
            profile["age"], profile["gender"], profile["height_cm"],
            profile["weight_kg"], profile["fitness_goal"],
            profile["workout_days_per_week"], profile["activity_level"],
            profile["experience_level"], profile["onboarding_complete"],
            profile["created_at"],
        )
        return dict(row)

    async def get_profile(self, user_id: str) -> dict | None:
        if self.pool is None:
            raise RuntimeError("PostgreSQL is not connected")
        row = await self.pool.fetchrow("SELECT * FROM users WHERE id = $1", user_id)
        return dict(row) if row else None

    async def delete_profile(self, user_id: str) -> None:
        if self.pool is None:
            raise RuntimeError("PostgreSQL is not connected")
        await self.pool.execute("DELETE FROM users WHERE id = $1", user_id)


postgres = PostgreSQL()
