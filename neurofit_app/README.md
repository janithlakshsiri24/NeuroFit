# NeuroFit mobile app

## Persistence and services

- PostgreSQL stores profiles through FastAPI.
- MongoDB stores workout sessions and readiness history through FastAPI.
- SQLite and SharedPreferences keep local copies for offline/demo use.
- Firebase Authentication handles online sign-in; the Offline Demo account is local-only.
- The app computes readiness and workout recommendations locally if FastAPI is unavailable.

The app calls the API at `http://10.0.2.2:8000/api` from the Android emulator. Start PostgreSQL, MongoDB, then FastAPI directly on Windows as described in the root README. Docker is optional.

## Offline demo

Choose **Continue in Offline Demo** on the login screen. It uses local data and does not require Firebase sign-in, PostgreSQL, MongoDB, FastAPI, or Docker.

## Firebase setup

Firebase is used for authentication only. See [FIREBASE_SETUP.md](FIREBASE_SETUP.md). User profiles and workout/recovery records are persisted by the PostgreSQL/MongoDB backend, not Firestore.
