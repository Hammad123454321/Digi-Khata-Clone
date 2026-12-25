"""Audit logs are kept for at least 90 days and aged out nightly."""
from datetime import datetime, timedelta, timezone

import pytest
from beanie import PydanticObjectId

from app.core.config import get_settings
from app.core.exceptions import BusinessLogicError
from app.models.admin import AdminAuditLog
from app.models.audit import AuditLog
from app.services import scheduler as scheduler_module
from app.services.cleanup import cleanup_service

settings = get_settings()


def _days_ago(days: int) -> datetime:
    return datetime.now(timezone.utc) - timedelta(days=days)


@pytest.mark.asyncio
async def test_retention_below_the_minimum_is_refused():
    business = PydanticObjectId()
    await AuditLog(business_id=business, action="x", entity_type="y", timestamp=_days_ago(10)).insert()
    try:
        with pytest.raises(BusinessLogicError):
            await cleanup_service.cleanup_audit_logs(retention_days=1, business_id=business)
        assert await AuditLog.find(AuditLog.business_id == business).count() == 1
    finally:
        await AuditLog.find(AuditLog.business_id == business).delete()


@pytest.mark.asyncio
async def test_cleanup_endpoint_refuses_short_retention(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    for path in ("/api/v1/cleanup/audit-logs?retention_days=7", "/api/v1/cleanup/all?audit_retention_days=7"):
        response = await client.post(path, headers=headers)
        assert response.status_code == 400, path


@pytest.mark.asyncio
async def test_default_run_keeps_a_year_and_ages_out_admin_logs():
    business = PydanticObjectId()
    await AuditLog(business_id=business, action="recent", entity_type="y", timestamp=_days_ago(200)).insert()
    await AuditLog(business_id=business, action="old", entity_type="y", timestamp=_days_ago(400)).insert()
    old_admin = AdminAuditLog(action="old_admin_test", created_at=_days_ago(400))
    new_admin = AdminAuditLog(action="new_admin_test", created_at=_days_ago(10))
    await old_admin.insert()
    await new_admin.insert()
    try:
        await cleanup_service.cleanup_audit_logs()

        remaining = [log.action for log in await AuditLog.find(AuditLog.business_id == business).to_list()]
        assert remaining == ["recent"]
        assert await AdminAuditLog.get(old_admin.id) is None
        assert await AdminAuditLog.get(new_admin.id) is not None
    finally:
        await AuditLog.find(AuditLog.business_id == business).delete()
        await AdminAuditLog.find({"action": {"$in": ["old_admin_test", "new_admin_test"]}}).delete()


def test_retention_is_scheduled_even_with_backups_off(monkeypatch):
    monkeypatch.setattr(settings, "BACKUP_ENABLED", False)
    monkeypatch.setattr(scheduler_module, "scheduler", None)
    sched = scheduler_module.get_scheduler()
    monkeypatch.setattr(sched, "start", lambda: None)

    scheduler_module.start_scheduler()

    assert [job.id for job in sched.get_jobs()] == ["cleanup_tasks"]
    monkeypatch.setattr(scheduler_module, "scheduler", None)
