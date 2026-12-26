"""Admin API endpoints for analytics, user/owner management, and email revocation."""
from typing import Optional
from fastapi import APIRouter, Depends, Query, Request

from app.schemas.admin import (
    AdminLoginRequest,
    AdminLoginResponse,
    AdminRevokeEmailRequest,
    AdminToggleStatusRequest,
    AdminMinBuildRequest,
)
from app.services.admin import admin_service
from app.services import app_release
from app.models.admin import AdminAuditLog
from app.services.key_rotation import key_rotation_service
from app.api.admin_deps import get_current_admin
from app.core.rate_limit import ip_rate_limit

router = APIRouter(prefix="/admin", tags=["Admin Portal"])


# ---------------------------------------------------------------------------
# Auth Endpoints
# ---------------------------------------------------------------------------

@router.post(
    "/auth/login",
    response_model=AdminLoginResponse,
    dependencies=[Depends(ip_rate_limit("admin_login", 20))],
)
async def admin_login(data: AdminLoginRequest, request: Request):
    """Authenticate administrator and receive Admin JWT."""
    forwarded = request.headers.get("X-Forwarded-For")
    ip = forwarded.split(",")[0].strip() if forwarded else (request.client.host if request.client else "unknown")
    return await admin_service.authenticate_admin(
        username=data.username,
        password=data.password,
        ip_address=ip,
    )


@router.get("/auth/me")
async def admin_me(admin_info: dict = Depends(get_current_admin)):
    """Verify admin session and retrieve admin profile details."""
    return {
        "authenticated": True,
        "username": admin_info.get("username", "admin"),
        "role": admin_info.get("role", "super_admin"),
    }


# ---------------------------------------------------------------------------
# Analytics Endpoints
# ---------------------------------------------------------------------------

@router.get("/analytics/overview")
async def get_analytics_overview(admin_info: dict = Depends(get_current_admin)):
    """Retrieve platform-wide analytics overview and metrics."""
    return await admin_service.get_analytics_overview()


@router.get("/system/encryption")
async def get_encryption_status(admin_info: dict = Depends(get_current_admin)):
    """State of the data encryption key."""
    return await key_rotation_service.get_rotation_status()


# ---------------------------------------------------------------------------
# User & Business Owner Management Endpoints
# ---------------------------------------------------------------------------

@router.get("/users")
async def list_users(
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=100),
    search: Optional[str] = Query(default=None),
    role_filter: Optional[str] = Query(default=None),
    status_filter: Optional[str] = Query(default=None),
    admin_info: dict = Depends(get_current_admin),
):
    """List and search users and business owners with pagination."""
    return await admin_service.list_users(
        page=page,
        limit=limit,
        search=search,
        role_filter=role_filter,
        status_filter=status_filter,
    )


@router.get("/users/{user_id}")
async def get_user_details(
    user_id: str,
    admin_info: dict = Depends(get_current_admin),
):
    """Get full details for a user including memberships and devices."""
    return await admin_service.get_user_details(user_id)


@router.post("/users/{user_id}/toggle-status")
async def toggle_user_status(
    user_id: str,
    data: AdminToggleStatusRequest,
    admin_info: dict = Depends(get_current_admin),
):
    """Activate or deactivate user account, evicting active sessions on deactivation."""
    return await admin_service.toggle_user_status(
        user_id=user_id,
        is_active=data.is_active,
        admin_username=admin_info.get("username", "admin"),
        ip_address=admin_info.get("ip_address"),
    )


@router.delete("/users/{user_id}")
async def delete_user(
    user_id: str,
    hard_delete: bool = Query(default=True),
    admin_info: dict = Depends(get_current_admin),
):
    """Permanently delete user/business owner everywhere from the database (or soft-delete if hard_delete=false)."""
    return await admin_service.delete_user(
        user_id=user_id,
        hard_delete=hard_delete,
        admin_username=admin_info.get("username", "admin"),
        ip_address=admin_info.get("ip_address"),
    )


# ---------------------------------------------------------------------------
# Email Revocation / Blacklist Endpoints
# ---------------------------------------------------------------------------

@router.get("/revoked-emails")
async def list_revoked_emails(
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=50, ge=1, le=100),
    search: Optional[str] = Query(default=None),
    admin_info: dict = Depends(get_current_admin),
):
    """List blacklisted emails with pagination and search."""
    return await admin_service.list_revoked_emails(page=page, limit=limit, search=search)


@router.post("/revoked-emails", status_code=201)
async def revoke_email(
    data: AdminRevokeEmailRequest,
    admin_info: dict = Depends(get_current_admin),
):
    """Add email to platform blacklist, blocking both signups and signins."""
    return await admin_service.revoke_email(
        email=data.email,
        reason=data.reason,
        admin_username=admin_info.get("username", "admin"),
        ip_address=admin_info.get("ip_address"),
    )


@router.delete("/revoked-emails/{email:path}")
async def unrevoke_email(
    email: str,
    admin_info: dict = Depends(get_current_admin),
):
    """Remove email from blacklist, restoring signup and signin capability."""
    return await admin_service.unrevoke_email(
        email=email,
        admin_username=admin_info.get("username", "admin"),
        ip_address=admin_info.get("ip_address"),
    )


# ---------------------------------------------------------------------------
# Audit Logs Endpoints
# ---------------------------------------------------------------------------

@router.get("/audit-logs")
async def get_audit_logs(
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=50, ge=1, le=100),
    admin_info: dict = Depends(get_current_admin),
):
    """Retrieve administrative action audit trail."""
    return await admin_service.get_audit_logs(page=page, limit=limit)


# ---------------------------------------------------------------------------
# App Releases
# ---------------------------------------------------------------------------

@router.get("/app-releases/{platform}")
async def get_app_releases(platform: str, admin_info: dict = Depends(get_current_admin)):
    """Latest build, minimum build and recent history."""
    info = await app_release.version_info(platform)
    info["history"] = await app_release.history(platform)
    return info


@router.put("/app-releases/{platform}/minimum")
async def set_app_minimum_build(
    platform: str,
    data: AdminMinBuildRequest,
    admin_info: dict = Depends(get_current_admin),
):
    """Builds older than this must update before they can be used."""
    previous = await app_release.min_build_number(platform)
    value = await app_release.set_min_build_number(platform, data.min_build_number)
    await AdminAuditLog(
        action="set_min_app_build",
        admin_username=admin_info.get("username", "admin"),
        target_id=platform,
        ip_address=admin_info.get("ip_address"),
        details={"from": previous, "to": value},
    ).insert()
    return {"platform": platform, "min_build_number": value}
