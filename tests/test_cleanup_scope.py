"""Cleanup must stay inside the caller's business."""
from datetime import datetime, timedelta, timezone

import pytest
from beanie import PydanticObjectId

from app.core.exceptions import BusinessLogicError
from app.models.audit import AuditLog
from app.models.backup import Backup
from app.services.cleanup import cleanup_service


def _old(days: int) -> datetime:
    return datetime.now(timezone.utc) - timedelta(days=days)


@pytest.mark.asyncio
async def test_backup_cleanup_only_touches_given_business():
    mine, theirs = PydanticObjectId(), PydanticObjectId()
    for business_id in (mine, theirs):
        await Backup(
            business_id=business_id,
            backup_type="manual",
            file_path="/nonexistent/backup.json",
            status="completed",
            backup_date=_old(90),
        ).insert()

    result = await cleanup_service.cleanup_expired_backups(retention_days=30, business_id=mine)

    assert result["cleaned"] == 1
    assert await Backup.find(Backup.business_id == mine).count() == 0
    assert await Backup.find(Backup.business_id == theirs).count() == 1
    await Backup.find(Backup.business_id == theirs).delete()


@pytest.mark.asyncio
async def test_audit_cleanup_only_touches_given_business():
    mine, theirs = PydanticObjectId(), PydanticObjectId()
    for business_id in (mine, theirs):
        await AuditLog(
            business_id=business_id,
            action="create",
            entity_type="customer",
            timestamp=_old(200),
        ).insert()

    result = await cleanup_service.cleanup_audit_logs(retention_days=90, business_id=mine)

    assert result["cleaned"] == 1
    assert await AuditLog.find(AuditLog.business_id == theirs).count() == 1
    await AuditLog.find(AuditLog.business_id == theirs).delete()


@pytest.mark.asyncio
@pytest.mark.parametrize("days", [0, -1])
async def test_cleanup_rejects_non_positive_retention(days):
    with pytest.raises(BusinessLogicError):
        await cleanup_service.cleanup_expired_backups(retention_days=days)
    with pytest.raises(BusinessLogicError):
        await cleanup_service.cleanup_audit_logs(retention_days=days)
