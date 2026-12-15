import hmac
import os

from fastapi import APIRouter, Depends, Header, HTTPException
from pydantic import BaseModel, Field

from ..services import form_analyzer

router = APIRouter(prefix="/api/form", tags=["form_analysis"])

class FormAnalysisRequest(BaseModel):
    exercise_name: str = Field(min_length=1, max_length=80)
    joint_angles: dict[str, float] = Field(max_length=64)


def require_internal_service_token(
    token: str = Header(default="", alias="X-Internal-Service-Token"),
) -> None:
    expected = os.getenv("FORM_ANALYSIS_INTERNAL_TOKEN", "")
    if len(expected) < 32:
        raise HTTPException(
            status_code=503,
            detail="Form analysis service authentication is not configured",
        )
    if not token or not hmac.compare_digest(token, expected):
        raise HTTPException(status_code=401, detail="Service authentication required")


@router.post("/analyze", dependencies=[Depends(require_internal_service_token)])
async def analyze_form(request: FormAnalysisRequest):
    result = form_analyzer.analyze(
        request.exercise_name, request.joint_angles
    )
    return result.dict() if result else {"message": "Form looks good"}
