CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    email VARCHAR(255) NOT NULL,
    display_name VARCHAR(120) NOT NULL,
    age INTEGER NOT NULL DEFAULT 0,
    gender VARCHAR(40) NOT NULL DEFAULT '',
    height_cm DOUBLE PRECISION NOT NULL DEFAULT 0,
    weight_kg DOUBLE PRECISION NOT NULL DEFAULT 0,
    fitness_goal VARCHAR(80) NOT NULL DEFAULT 'general_fitness',
    workout_days_per_week INTEGER NOT NULL DEFAULT 3,
    activity_level VARCHAR(40) NOT NULL DEFAULT 'moderate',
    experience_level VARCHAR(40) NOT NULL DEFAULT 'beginner',
    onboarding_complete BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS users_email_idx ON users(email);
