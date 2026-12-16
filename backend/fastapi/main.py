import asyncio
import logging
import os
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from app.database.mongodb import mongodb
from app.database.postgres import postgres
from app.routers import readiness, workout, form_analysis, users
from app.routers import training, passkeys
from app.routers import guidance

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format="%(asctime)s %(levelname)s %(name)s %(message)s",
)
logger = logging.getLogger("neurofit.api")


def production() -> bool:
    return os.getenv("ENV", "development").strip().lower() in {"production", "prod"}


# Interactive docs describe every route and model. That is useful while
# developing and is needless attack surface in production.
_docs = {"docs_url": None, "redoc_url": None, "openapi_url": None} if production() else {}


@asynccontextmanager
async def lifespan(app: FastAPI):
    postgres_dsn = os.getenv("POSTGRES_DSN")
    if not postgres_dsn:
        raise RuntimeError("Set POSTGRES_DSN before starting the backend")
    mongodb_uri = os.getenv("MONGODB_URI", "mongodb://localhost:27017/neurofit")
    attempts = max(1, int(os.getenv("DB_CONNECT_ATTEMPTS", "5")))
    # A database that is merely slow to accept connections, which is normal when
    # the whole stack starts at once, should not kill the API container.
    for attempt in range(1, attempts + 1):
        try:
            await postgres.connect(postgres_dsn)
            try:
                await mongodb.connect(mongodb_uri)
            except Exception:
                await postgres.disconnect()
                raise
            break
        except Exception as error:
            if attempt == attempts:
                logger.error("Databases unreachable after %s attempts: %s", attempts, error)
                raise
            delay = min(2 ** attempt, 15)
            logger.warning(
                "Database connection attempt %s/%s failed (%s); retrying in %ss",
                attempt, attempts, error, delay,
            )
            await asyncio.sleep(delay)
    if mongodb.degraded_indexes:
        logger.error(
            "Started with unenforced unique indexes: %s",
            ", ".join(mongodb.degraded_indexes),
        )
    try:
        yield
    finally:
        await mongodb.disconnect()
        await postgres.disconnect()


app = FastAPI(
    title="NeuroFit API",
    description="AI-powered fitness ecosystem backend",
    version="1.0.0",
    lifespan=lifespan,
    **_docs,
)

MAX_REQUEST_BYTES = int(os.getenv("MAX_REQUEST_BYTES", str(2 * 1024 * 1024)))


@app.middleware("http")
async def guard_request(request: Request, call_next):
    """Reject oversized bodies early and set baseline response headers."""
    declared = request.headers.get("content-length")
    if declared is not None:
        try:
            if int(declared) > MAX_REQUEST_BYTES:
                return JSONResponse(
                    status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                    content={"detail": "Request body is too large"},
                )
        except ValueError:
            return JSONResponse(
                status_code=status.HTTP_400_BAD_REQUEST,
                content={"detail": "Invalid Content-Length header"},
            )
    response = await call_next(request)
    response.headers.setdefault("X-Content-Type-Options", "nosniff")
    response.headers.setdefault("X-Frame-Options", "DENY")
    response.headers.setdefault("Referrer-Policy", "no-referrer")
    response.headers.setdefault("Cross-Origin-Opener-Policy", "same-origin")
    response.headers.setdefault(
        "Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'"
    )
    response.headers.setdefault(
        "Permissions-Policy", "camera=(), microphone=(), geolocation=()"
    )
    if production():
        response.headers.setdefault(
            "Strict-Transport-Security", "max-age=31536000; includeSubDomains"
        )
    return response


@app.exception_handler(Exception)
async def unhandled_error(request: Request, error: Exception):
    """One shape for unexpected failures, and a log entry for every one.

    The client is told nothing about the failure beyond that it occurred;
    the detail goes to the server log.
    """
    logger.exception("Unhandled error on %s %s", request.method, request.url.path)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={"detail": "The server could not complete that request"},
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


@app.get("/health")
async def health_check():
    connected = postgres.pool is not None and mongodb.db is not None
    payload = {
        "status": "healthy" if connected else "degraded",
        "service": "neurofit-api",
        "postgresql": postgres.pool is not None,
        "mongodb": mongodb.db is not None,
    }
    if mongodb.degraded_indexes:
        payload["status"] = "degraded"
        payload["degraded_indexes"] = mongodb.degraded_indexes
    return payload
