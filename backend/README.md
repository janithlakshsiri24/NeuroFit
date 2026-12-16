# NeuroFit backend

The current database design is PostgreSQL for user profiles and MongoDB for workout sessions and readiness-score history. FastAPI connects to both at startup. It creates the PostgreSQL profile table and MongoDB indexes when connected.

## Native Windows services (no Docker)

Install PostgreSQL and MongoDB Community Server, and start both local services. Create a PostgreSQL role/database for NeuroFit:

```sql
CREATE USER neurofit WITH PASSWORD 'choose-a-local-password';
CREATE DATABASE neurofit OWNER neurofit;
```

Open PowerShell in `backend/fastapi`, install the Python requirements, set the local DSNs, then start FastAPI:

```powershell
python -m pip install -r requirements.txt
$env:POSTGRES_DSN = Read-Host "Enter your private PostgreSQL connection string"
$env:MONGODB_URI = 'mongodb://127.0.0.1:27017/neurofit'
python -m uvicorn main:app --host 0.0.0.0 --port 8000
```

The Android emulator reaches the host at `http://10.0.2.2:8000/api`. Check `http://127.0.0.1:8000/health` on the host; both database flags should be `true`.

`POSTGRES_DSN` and `MONGODB_URI` can be changed for cloud or remote development databases. Keep credentials out of source control and restrict any remote database to trusted clients.

## Docker Compose

The Compose stack starts PostgreSQL, MongoDB, and FastAPI. The Node package is retired and is not part of the active stack. Copy `backend/.env.example` to `backend/.env`, replace the local database password, set `POSTGRES_DSN` to use the Compose hostname `postgres`, and set `MONGODB_URI` to use `mongodb://mongodb:27017/neurofit`. Keep `backend/.env` out of version control. Then run `docker compose up --build` from `backend/`.

## API and identity

FastAPI mounts `/api/users`, `/api/workout`, `/api/readiness`, `/api/training`, `/api/form`, `/api/passkeys`, and `/api/guidance`. User profiles are stored in PostgreSQL. Workout sessions, readiness history, training operations, consent, and audit records use MongoDB. Profile, workout-write, readiness, training-sync, and user-scoped data routes verify Firebase ID tokens and enforce the authenticated UID as the owner. The form-analysis endpoint uses a separate internal service token and is not called by the Flutter app. `/health` reports database connection status; it does not replace authenticated health checks.

See [ENV_SETUP.md](../ENV_SETUP.md) and [`fastapi/training.env.example`](fastapi/training.env.example) for configuration names. Configure TLS at the trusted reverse proxy or hosting platform before exposing the API publicly.
