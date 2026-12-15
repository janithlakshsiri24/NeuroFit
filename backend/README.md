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

## Optional Docker Compose

`docker-compose.yml` remains as an optional local stack with PostgreSQL, MongoDB, FastAPI, and the Node service. It is not required to run the Flutter app's Offline Demo. Use the native services above while Docker Desktop is unavailable.

## Data routes

- `PUT /api/users/profile` and `GET /api/users/{uid}/profile` store structured profiles in PostgreSQL.
- `POST /api/workout/session`, `PUT /api/workout/session/{id}`, and `GET /api/users/{uid}/history` store/query workout records in MongoDB.
- `POST /api/readiness/score?user_id={uid}` stores a readiness result in MongoDB.
- `/health` reports API/database connection status.

These routes are for the local undergraduate prototype. They do not yet validate Firebase ID tokens server-side; keep the API bound to a trusted development network until token verification is added.
