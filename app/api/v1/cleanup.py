"""Cleanup API endpoints."""
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.api.dependencies import get_current_business, require_role
from app.models.business import Business
from app.models.user import UserMembership
from app.services.cleanup import cleanup_service
from app.core.config import get_settings
from app.core.logging import get_logger

router = APIRouter(prefix="/cleanup", tags=["cleanup"])
settings = get_settings()
logger = get_logger(__name__)


@router.post("/audit-logs")
async def cleanup_audit_logs(
    retention_days: Optional[int] = Query(None, ge=1),
    current_business: Business = Depends(get_current_business),
    _membership: UserMembership = Depends(require_role("owner")),
):
    """
    Clean up old audit logs.

    Args:
        retention_days: Number of days to retain (defaults to configured value,
            at least AUDIT_LOG_MIN_RETENTION_DAYS, at most 365)
    """
    if retention_days and retention_days > settings.AUDIT_LOG_MAX_RETENTION_DAYS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Retention cannot exceed {settings.AUDIT_LOG_MAX_RETENTION_DAYS} days",
        )

    result = await cleanup_service.cleanup_audit_logs(
        retention_days=retention_days, business_id=current_business.id
    )
    return result


@router.post("/backups")
async def cleanup_backups(
    retention_days: Optional[int] = Query(None, ge=1),
    current_business: Business = Depends(get_current_business),
    _membership: UserMembership = Depends(require_role("owner")),
):
    """
    Clean up expired backups.

    Args:
        retention_days: Number of days to retain (defaults to configured value)
    """
    result = await cleanup_service.cleanup_expired_backups(
        retention_days=retention_days, business_id=current_business.id
    )
    return result


@router.post("/all")
async def cleanup_all(
    audit_retention_days: Optional[int] = Query(None, ge=1),
    backup_retention_days: Optional[int] = Query(None, ge=1),
    current_business: Business = Depends(get_current_business),
    _membership: UserMembership = Depends(require_role("owner")),
):
    """
    Run all cleanup tasks.
    
    Args:
        audit_retention_days: Audit log retention (defaults to configured value)
        backup_retention_days: Backup retention (defaults to configured value)
    """
    if (
        audit_retention_days
        and audit_retention_days > settings.AUDIT_LOG_MAX_RETENTION_DAYS
    ):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Audit retention cannot exceed {settings.AUDIT_LOG_MAX_RETENTION_DAYS} days",
        )
    if audit_retention_days and audit_retention_days < settings.AUDIT_LOG_MIN_RETENTION_DAYS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Audit logs are kept for at least {settings.AUDIT_LOG_MIN_RETENTION_DAYS} days",
        )

    result = await cleanup_service.run_all_cleanups(
        audit_retention_days=audit_retention_days,
        backup_retention_days=backup_retention_days,
        business_id=current_business.id,
    )
    return result
