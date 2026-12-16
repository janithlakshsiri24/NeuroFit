import asyncio
from datetime import datetime, timezone

from fastapi import APIRouter, HTTPException, Depends, Query
from pydantic import BaseModel, Field
from .training import identity

from ..database.mongodb import mongodb
from ..database.postgres import postgres
from ..models.user import UserProfileSync

router = APIRouter(prefix="/api/users", tags=["users"])
PRIVACY_POLICY_VERSION = "neurofit-privacy-v1"


class PrivacyConsentUpdate(BaseModel):
    policy_version: str = Field(min_length=1, max_length=80)
    health_data_processing: bool


@router.put("/profile")
async def save_profile(profile: UserProfileSync, user: dict = Depends(identity)):
    if profile.id != user['uid']:
        raise HTTPException(403, 'This profile belongs to another account')
    if postgres.pool is None:
        raise HTTPException(status_code=503, detail="PostgreSQL is unavailable")
    record = profile.model_dump()
    # The verified token is authoritative for the address. Passkey sign-in can
    # produce a token without an email claim, so the submitted value is kept
    # only in that case.
    verified_email = user.get("email")
    if verified_email:
        record["email"] = verified_email
    try:
        return await postgres.save_profile(record)
    except Exception as error:
        raise HTTPException(status_code=500, detail="Profile could not be saved") from error


@router.get("/{user_id}/profile")
async def get_profile(user_id: str, user: dict = Depends(identity)):
    if user_id != user['uid']:
        raise HTTPException(403, 'This profile belongs to another account')
    if postgres.pool is None:
        raise HTTPException(status_code=503, detail="PostgreSQL is unavailable")
    profile = await postgres.get_profile(user_id)
    if profile is None:
        raise HTTPException(status_code=404, detail="Profile not found")
    return profile


@router.get("/{user_id}/history")
async def get_workout_history(
    user_id: str,
    offset: int = Query(default=0, ge=0),
    limit: int = Query(default=100, ge=1, le=500),
    user: dict = Depends(identity),
):
    if user_id != user['uid']:
        raise HTTPException(403, 'This history belongs to another account')
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    return await mongodb.get_workout_history(user_id, limit=limit, offset=offset)


@router.get("/{user_id}/progress")
async def get_user_progress(user_id: str, user: dict = Depends(identity)):
    if user_id != user['uid']:
        raise HTTPException(403, 'This progress belongs to another account')
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    workouts = await mongodb.get_workout_history(user_id, limit=30)
    readiness = await mongodb.get_readiness_history(user_id, limit=30)
    return {"workouts": workouts, "readiness": readiness}


@router.get("/me/privacy-consent")
async def get_privacy_consent(user: dict = Depends(identity)):
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    consent = await mongodb.db.privacy_consents.find_one({"uid": user["uid"]})
    return {
        "policy_version": PRIVACY_POLICY_VERSION,
        "health_data_processing": bool(
            consent and consent.get("health_data_processing") is True
        ),
        "updated_at": consent.get("updated_at") if consent else None,
    }


@router.put("/me/privacy-consent")
async def update_privacy_consent(
    payload: PrivacyConsentUpdate, user: dict = Depends(identity)
):
    if mongodb.db is None:
        raise HTTPException(status_code=503, detail="MongoDB is unavailable")
    if payload.policy_version != PRIVACY_POLICY_VERSION:
        raise HTTPException(status_code=409, detail="Privacy notice version changed")
    updated_at = datetime.now(timezone.utc).isoformat()
    document = {
        "uid": user["uid"],
        "policy_version": payload.policy_version,
        "health_data_processing": payload.health_data_processing,
        "updated_at": updated_at,
    }
    await mongodb.db.privacy_consents.replace_one(
        {"uid": user["uid"]}, document, upsert=True
    )
    return {key: value for key, value in document.items() if key != "uid"}


@router.get("/me/export")
async def export_account_data(user: dict = Depends(identity)):
    if mongodb.db is None or postgres.pool is None:
        raise HTTPException(status_code=503, detail="Account data stores are unavailable")
    uid = user["uid"]
    try:
        profile = await postgres.get_profile(uid)
        collections: dict[str, list[dict]] = {}
        ownership_query = {
            "$or": [{"uid": uid}, {"user_id": uid}, {"userId": uid}]
        }
        for name in await mongodb.db.list_collection_names():
            if name == "readiness_rate_limits":
                continue
            cursor = mongodb.db[name].find(ownership_query, {"_id": 0})
            rows = await cursor.to_list(length=None)
            if rows:
                collections[name] = rows
        return {
            "format": "neurofit-account-export",
            "version": 1,
            "exported_at": datetime.now(timezone.utc),
            "account_id": uid,
            "profile": profile,
            "mongo_data": collections,
        }
    except HTTPException:
        raise
    except Exception as error:
        raise HTTPException(status_code=503, detail="Account export could not be prepared") from error


@router.delete("/me")
async def delete_account(user: dict = Depends(identity)):
    """Erase this account's owned records, then delete its Firebase identity.

    The operations are idempotent so an interrupted request can be retried.
    """
    if mongodb.db is None or postgres.pool is None:
        raise HTTPException(status_code=503, detail="Account data stores are unavailable")
    uid = user["uid"]
    try:
        ownership_query = {
            "$or": [{"uid": uid}, {"user_id": uid}, {"userId": uid}]
        }
        for name in await mongodb.db.list_collection_names():
            await mongodb.db[name].delete_many(ownership_query)
        await postgres.delete_profile(uid)
    except Exception as error:
        raise HTTPException(status_code=503, detail="Account data could not be fully erased") from error

    try:
        import firebase_admin
        from firebase_admin import auth

        try:
            firebase_admin.get_app()
        except ValueError:
            raise HTTPException(status_code=503, detail="Firebase Admin is not configured")
        try:
            await asyncio.to_thread(auth.delete_user, uid)
        except auth.UserNotFoundError:
            pass
    except HTTPException:
        raise
    except Exception as error:
        # Data stores are already erased; retrying DELETE is safe and will retry Firebase.
        raise HTTPException(
            status_code=503,
            detail="Stored data was erased, but Firebase account deletion failed; retry the deletion",
        ) from error
    return {"deleted": True}
