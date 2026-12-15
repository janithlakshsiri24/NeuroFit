from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.database.mongodb import mongodb
from app.database.postgres import postgres
from app.routers import readiness, workout, form_analysis, users
from app.routers import training, passkeys
from app.routers import guidance
import os

app = FastAPI(
    title="NeuroFit API",
    description="AI-powered fitness ecosystem backend",
    version="1.0.0",
)

def cors_origins() -> list[str]:
    """Explicit allowlist. Wildcard origins cannot be combined with credentials."""
    configured = os.getenv("CORS_ORIGINS", "")
    origins = [origin.strip() for origin in configured.split(",") if origin.strip()]
    if origins:
        return origins
    return [
        "http://localhost",
        "http://localhost:3000",
        "http://localhost:8080",
        "http://127.0.0.1:3000",
        "http://127.0.0.1:8080",
    ]


app.add_middleware(
    CORSMiddleware,
    allow_origins=cors_origins(),
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(readiness.router)
app.include_router(workout.router)
app.include_router(form_analysis.router)
app.include_router(users.router)
app.include_router(training.router)
app.include_router(passkeys.router)
app.include_router(guidance.router)


@app.on_event("startup")
async def connect_databases():
    postgres_dsn = os.getenv("POSTGRES_DSN")
    if not postgres_dsn:
        raise RuntimeError("Set POSTGRES_DSN before starting the backend")
    await postgres.connect(postgres_dsn)
    try:
        await mongodb.connect(os.getenv(
            "MONGODB_URI", "mongodb://localhost:27017/neurofit"
        ))
    except Exception:
        await postgres.disconnect()
        raise


@app.on_event("shutdown")
async def close_databases():
    await mongodb.disconnect()
    await postgres.disconnect()

@app.get("/health")
async def health_check():
    return {
        "status": "healthy" if postgres.pool is not None and mongodb.db is not None else "degraded",
        "service": "neurofit-api",
        "postgresql": postgres.pool is not None,
        "mongodb": mongodb.db is not None,
    }
