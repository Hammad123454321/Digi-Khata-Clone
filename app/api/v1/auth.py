"""Authentication endpoints."""
from fastapi import APIRouter, Depends, HTTPException
from starlette.requests import Request

from app.core.exceptions import AuthenticationError
from app.core.rate_limit import ip_rate_limit
from app.core.translations import translate, get_user_language
from app.schemas.auth import (
    OTPRequest,
    OTPVerify,
    TokenRefresh,
    LogoutRequest,
    PINSet,
    PINVerify,
    TokenResponse,
    NameUpdate,
)
from app.services.auth import auth_service
from app.api.dependencies import (
    get_current_user,
    get_current_membership,
    get_current_permissions,
)
from app.models.user import User
from app.models.user import UserMembership
from app.models.business import Business

router = APIRouter(prefix="/auth", tags=["Authentication"])


@router.post("/request-otp", response_model=dict, dependencies=[Depends(ip_rate_limit("auth_request_otp", 60))])
async def request_otp(data: OTPRequest, request: Request):
    """Request OTP for email address."""
    language = get_user_language(request=request)
    return await auth_service.request_otp(data.email, language=language)


@router.post("/verify-otp", response_model=TokenResponse, dependencies=[Depends(ip_rate_limit("auth_verify_otp", 120))])
async def verify_otp(data: OTPVerify, request: Request):
    """Verify OTP and get access token."""
    language = get_user_language(request=request)
    return await auth_service.verify_otp(data.email, data.otp, data.device_id, data.device_name, language=language)


@router.post("/refresh", response_model=dict, dependencies=[Depends(ip_rate_limit("auth_refresh", 600))])
async def refresh_token(data: TokenRefresh):
    """Refresh access token."""
    return await auth_service.refresh_access_token(
        data.refresh_token, data.device_id
    )


@router.post("/logout", response_model=dict)
async def logout(
    data: LogoutRequest,
    current_user: User = Depends(get_current_user),
):
    """Logout current device/session."""
    return await auth_service.logout(
        str(current_user.id),
        data.refresh_token,
        data.device_id,
    )


@router.post("/set-pin", response_model=dict)
async def set_pin(data: PINSet, current_user: User = Depends(get_current_user)):
    """Set PIN for user."""
    return await auth_service.set_pin(str(current_user.id), data.pin)


@router.post("/verify-pin", response_model=dict)
async def verify_pin(
    data: PINVerify,
    current_user: User = Depends(get_current_user),
):
    """Verify PIN for user."""
    language = get_user_language(user=current_user)
    is_valid = await auth_service.verify_pin(str(current_user.id), data.pin, language)
    if not is_valid:
        raise AuthenticationError(translate("invalid_pin", language))
    return {"valid": True}


@router.patch("/me/language", response_model=dict)
async def update_language(
    language: str,
    current_user: User = Depends(get_current_user),
):
    """Update current user's language preference."""
    current_language = get_user_language(user=current_user)
    
    if language not in ("en", "ur", "ar"):
        raise HTTPException(
            status_code=400,
            detail=translate("invalid_language", current_language)
        )

    current_user.language_preference = language
    await current_user.save()

    return {"language_preference": current_user.language_preference}


@router.patch("/me/name", response_model=dict)
async def update_name(
    data: NameUpdate,
    current_user: User = Depends(get_current_user),
):
    """Change the user's name; businesses they own show it as the owner."""
    name = data.name.strip()
    current_user.name = name
    await current_user.save()
    await Business.find(Business.owner_user_id == current_user.id).update(
        {"$set": {"owner_name": name}}
    )
    return {"name": name}


@router.get("/me/permissions", response_model=dict)
async def get_my_permissions(
    current_user: User = Depends(get_current_user),
    membership: UserMembership = Depends(get_current_membership),
    permissions: dict = Depends(get_current_permissions),
):
    """Get effective permissions for selected business membership."""
    return {
        "user_id": str(current_user.id),
        "business_id": str(membership.business_id),
        "legacy_role": membership.role.value,
        "role_id": str(membership.custom_role_id) if membership.custom_role_id else None,
        "permissions": permissions,
    }

