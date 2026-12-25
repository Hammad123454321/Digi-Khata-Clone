"""Sync endpoints for multi-device synchronization."""
from typing import List, Optional
from urllib.parse import unquote

from fastapi import APIRouter, Depends, Header

from app.api.dependencies import get_current_user, get_current_business
from app.models.user import User
from app.models.business import Business
from app.schemas.sync import (
    SyncPullRequest,
    SyncPullResponse,
    SyncPushRequest,
    SyncPushResponse,
    SyncStatusResponse,
    SyncChangeResponse,
)
from app.services.device import device_service
from app.services.sync import sync_service

router = APIRouter(prefix="/sync", tags=["Sync"])

_DEVICE_TYPES = {"android", "ios", "web", "windows", "macos", "linux"}


async def get_sync_device_id(
    current_user: User = Depends(get_current_user),
    current_business: Business = Depends(get_current_business),
    x_device_id: str = Header(..., description="Device ID"),
    x_device_name: Optional[str] = Header(None, description="URL-encoded device name"),
    x_device_type: Optional[str] = Header(None, description="Platform, such as android, ios or web"),
) -> str:
    """Register a member's device on its first sync with this business.

    Login only registers devices for businesses that already exist, so a
    business created (or joined) after login had no device record and every
    sync call failed until the user signed in again. A revoked device stays
    revoked here.
    """
    await device_service.register_device(
        business_id=current_business.id,
        user_id=current_user.id,
        device_id=x_device_id,
        device_name=unquote(x_device_name)[:255] if x_device_name else None,
        device_type=x_device_type if x_device_type in _DEVICE_TYPES else None,
        reactivate=False,
    )
    return x_device_id


@router.post("/pull", response_model=SyncPullResponse)
async def pull_changes(
    request: SyncPullRequest,
    current_business: Business = Depends(get_current_business),
    x_device_id: str = Depends(get_sync_device_id),
):
    """Pull changes from server since last sync."""
    changes, next_cursor, has_more = await sync_service.pull_changes(
        business_id=str(current_business.id),
        device_id=x_device_id,
        cursor=request.cursor,
        entity_types=request.entity_types,
        limit=request.limit,
    )

    # Get total count for reference
    total_count = len(changes)

    return SyncPullResponse(
        changes=changes,
        next_cursor=next_cursor,
        has_more=has_more,
        total_count=total_count,
    )


@router.post("/push", response_model=SyncPushResponse)
async def push_changes(
    request: SyncPushRequest,
    current_business: Business = Depends(get_current_business),
    x_device_id: str = Depends(get_sync_device_id),
):
    """Push local changes to server."""
    accepted, conflicts, rejected = await sync_service.push_changes(
        business_id=str(current_business.id),
        device_id=x_device_id,
        changes=request.changes,
    )

    # Generate next cursor (current timestamp)
    from datetime import datetime, timezone

    next_cursor = datetime.now(timezone.utc).isoformat()

    return SyncPushResponse(
        accepted=accepted,
        conflicts=conflicts,
        rejected=rejected,
        next_cursor=next_cursor,
    )


@router.get("/status", response_model=SyncStatusResponse)
async def get_sync_status(
    current_business: Business = Depends(get_current_business),
    x_device_id: str = Depends(get_sync_device_id),
):
    """Get sync status for current device."""
    status = await sync_service.get_sync_status(
        business_id=str(current_business.id),
        device_id=x_device_id,
    )

    return SyncStatusResponse(**status)
