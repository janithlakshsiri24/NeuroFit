"""Passkeys attach to an existing Firebase account; verified logins return a custom token."""
import asyncio
import json
import os
import secrets
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, Field
from webauthn import (generate_registration_options, generate_authentication_options,
                      verify_registration_response, verify_authentication_response)
from webauthn.helpers import options_to_json, bytes_to_base64url, base64url_to_bytes
from webauthn.helpers.structs import AuthenticatorSelectionCriteria, UserVerificationRequirement, ResidentKeyRequirement

from ..database.mongodb import mongodb
from ..services.readiness_limits import enforce_rate_limit
from .training import identity, database, audit

router = APIRouter(prefix="/api/passkeys", tags=["passkeys"])


async def limit_by_caller(request: Request, route: str, max_requests: int) -> None:
    """Rate limit an unauthenticated route by client address.

    Passkey login cannot require a token, since obtaining one is its purpose.
    Without a limit it is an unauthenticated write into MongoDB.
    """
    caller = request.client.host if request.client else "unknown"
    await enforce_rate_limit(
        caller, route, mongodb.db, max_requests=max_requests,
        message="Too many passkey attempts; try again shortly",
    )


def configuration():
    rp = os.getenv("PASSKEY_RP_ID")
    origins = list(filter(None, os.getenv("PASSKEY_ORIGINS", "").split(",")))
    if not rp or not origins:
        raise HTTPException(503, "Configure the passkey domain and Android asset links first")
    return rp, origins


class Ceremony(BaseModel):
    # requestId is a 32-byte urlsafe token issued by this server. The credential
    # shape is defined by WebAuthn and validated by the library that consumes
    # it; overall size is bounded by the request limit in main.py.
    requestId: str = Field(min_length=16, max_length=128)
    credential: dict


async def challenge(options, uid: str | None, kind: str):
    db = database()
    await db.passkey_challenges.create_index("expires", expireAfterSeconds=0)
    request_id = secrets.token_urlsafe(32)
    await db.passkey_challenges.insert_one({"id": request_id, "uid": uid, "kind": kind,
        "challenge": bytes_to_base64url(options.challenge),
        "expires": datetime.now(timezone.utc) + timedelta(minutes=3)})
    return {"requestId": request_id, "options": json.loads(options_to_json(options))}


async def consume(request: Ceremony, kind: str, uid: str | None = None):
    query = {"id": request.requestId, "kind": kind,
             "expires": {"$gt": datetime.now(timezone.utc)}}
    if uid is not None:
        query["uid"] = uid
    row = await database().passkey_challenges.find_one_and_delete(query)
    if row is None:
        raise HTTPException(400, "Passkey request expired; try again")
    return row


@router.get("/configuration")
async def status():
    return {"enabled": bool(os.getenv("PASSKEY_RP_ID") and os.getenv("PASSKEY_ORIGINS")),
            "rpId": os.getenv("PASSKEY_RP_ID")}


@router.post("/register/options")
async def register_options(user: dict = Depends(identity)):
    rp, _ = configuration()
    options = generate_registration_options(rp_id=rp, rp_name="NeuroFit",
        user_id=user["uid"].encode(), user_name=user.get("email", user["uid"]),
        authenticator_selection=AuthenticatorSelectionCriteria(
            resident_key=ResidentKeyRequirement.REQUIRED,
            user_verification=UserVerificationRequirement.REQUIRED))
    return await challenge(options, user["uid"], "register")


@router.post("/register/verify")
async def register_verify(request: Ceremony, user: dict = Depends(identity)):
    rp, origins = configuration()
    row = await consume(request, "register", user["uid"])
    try:
        result = verify_registration_response(credential=request.credential,
            expected_challenge=base64url_to_bytes(row["challenge"]),
            expected_rp_id=rp, expected_origin=origins, require_user_verification=True)
        await database().passkey_credentials.create_index("credentialId", unique=True)
        await database().passkey_credentials.insert_one({"uid": user["uid"],
            "credentialId": bytes_to_base64url(result.credential_id),
            "publicKey": bytes_to_base64url(result.credential_public_key),
            "signCount": result.sign_count})
        await audit(user["uid"], "passkey.register", "credential")
        return {"registered": True}
    except Exception as error:
        raise HTTPException(400, "Passkey registration could not be verified") from error


@router.post("/login/options")
async def login_options(request: Request):
    await limit_by_caller(request, "passkey.login.options", 20)
    rp, _ = configuration()
    return await challenge(generate_authentication_options(rp_id=rp,
        user_verification=UserVerificationRequirement.REQUIRED), None, "login")


@router.post("/login/verify")
async def login_verify(request: Ceremony, http_request: Request):
    await limit_by_caller(http_request, "passkey.login.verify", 20)
    rp, origins = configuration()
    row = await consume(request, "login")
    credential = await database().passkey_credentials.find_one({"credentialId": request.credential.get("id")})
    if not credential:
        raise HTTPException(401, "This passkey is not registered")
    try:
        result = verify_authentication_response(credential=request.credential,
            expected_challenge=base64url_to_bytes(row["challenge"]), expected_rp_id=rp,
            expected_origin=origins, credential_public_key=base64url_to_bytes(credential["publicKey"]),
            credential_current_sign_count=credential["signCount"], require_user_verification=True)
        from firebase_admin import auth
        import firebase_admin
        try:
            firebase_admin.get_app()
        except ValueError:
            firebase_admin.initialize_app(options={"projectId": os.getenv("FIREBASE_PROJECT_ID")})
        # A service-account signing credential is required to mint custom tokens.
        updated = await database().passkey_credentials.update_one({"_id": credential["_id"], "signCount": credential["signCount"]},
            {"$set": {"signCount": result.new_sign_count}})
        if updated.matched_count != 1:
            raise ValueError("Credential changed during verification")
        token = await asyncio.to_thread(auth.create_custom_token, credential["uid"])
        await audit(credential["uid"], "passkey.login", "credential")
        return {"token": token.decode()}
    except Exception as error:
        raise HTTPException(401, "Passkey login could not be verified") from error
