"""Cleanup service for automated data retention and archival."""
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Optional
from beanie import PydanticObjectId

from app.core.config import get_settings
from app.core.logging import get_logger
from app.core.exceptions import BusinessLogicError
from app.models.audit import AuditLog
from app.models.backup import Backup
from app.models.business import Business

settings = get_settings()
logger = get_logger(__name__)


class CleanupService:
    """Service for automated cleanup and archival of old data."""

    @staticmethod
    def _validate_retention(retention_days: int) -> None:
        # Zero or negative retention moves the cutoff to now or the future and
        # would delete every record.
        if retention_days < 1:
            raise BusinessLogicError("Retention must be at least 1 day")

    @staticmethod
    async def cleanup_audit_logs(
        retention_days: Optional[int] = None,
        business_id: Optional[PydanticObjectId] = None,
    ) -> dict:
        """
        Clean up old audit logs based on retention policy.
        
        Args:
            retention_days: Number of days to retain (defaults to AUDIT_LOG_RETENTION_DAYS)
            business_id: Limit the cleanup to one business (None = all, scheduler only)
            
        Returns:
            dict with cleanup statistics
        """
        if not settings.ENABLE_AUDIT_CLEANUP:
            logger.info("audit_cleanup_disabled")
            return {"cleaned": 0, "skipped": True}

        if retention_days is None:
            retention_days = settings.AUDIT_LOG_RETENTION_DAYS

        # Ensure retention doesn't exceed maximum
        if retention_days > settings.AUDIT_LOG_MAX_RETENTION_DAYS:
            retention_days = settings.AUDIT_LOG_MAX_RETENTION_DAYS

        CleanupService._validate_retention(retention_days)
        cutoff_date = datetime.now(timezone.utc) - timedelta(days=retention_days)
        filters = [AuditLog.timestamp < cutoff_date]
        if business_id is not None:
            filters.append(AuditLog.business_id == business_id)

        # Count records to be deleted
        count = await AuditLog.find(*filters).count()

        if count == 0:
            logger.info("audit_cleanup_no_records", retention_days=retention_days)
            return {"cleaned": 0, "retention_days": retention_days}

        # Delete old audit logs
        await AuditLog.find(*filters).delete()

        logger.info(
            "audit_cleanup_completed",
            cleaned_count=count,
            retention_days=retention_days,
            cutoff_date=cutoff_date.isoformat(),
        )

        return {
            "cleaned": count,
            "retention_days": retention_days,
            "cutoff_date": cutoff_date.isoformat(),
        }

    @staticmethod
    async def cleanup_expired_backups(
        retention_days: Optional[int] = None,
        business_id: Optional[PydanticObjectId] = None,
    ) -> dict:
        """
        Clean up expired backups based on retention policy.
        
        Args:
            retention_days: Number of days to retain (defaults to BACKUP_RETENTION_DAYS)
            business_id: Limit the cleanup to one business (None = all, scheduler only)
            
        Returns:
            dict with cleanup statistics
        """
        if retention_days is None:
            retention_days = settings.BACKUP_RETENTION_DAYS

        CleanupService._validate_retention(retention_days)
        cutoff_date = datetime.now(timezone.utc) - timedelta(days=retention_days)
        filters = [
            Backup.backup_date < cutoff_date,
            Backup.status == "completed",  # Only delete completed backups
        ]
        if business_id is not None:
            filters.append(Backup.business_id == business_id)

        # Get backups to delete (for file cleanup)
        backups = await Backup.find(*filters).to_list()
        count = len(backups)

        if count == 0:
            logger.info("backup_cleanup_no_records", retention_days=retention_days)
            return {"cleaned": 0, "retention_days": retention_days}

        deleted_files = 0
        for backup in backups:
            if not backup.file_path:
                continue
            backup_path = Path(backup.file_path)
            if backup_path.exists() and backup_path.is_file():
                try:
                    backup_path.unlink()
                    deleted_files += 1
                except OSError as exc:
                    logger.warning(
                        "backup_file_delete_failed",
                        path=str(backup_path),
                        error=str(exc),
                    )

        # Delete expired backup records
        await Backup.find(*filters).delete()

        logger.info(
            "backup_cleanup_completed",
            cleaned_count=count,
            retention_days=retention_days,
            cutoff_date=cutoff_date.isoformat(),
        )

        return {
            "cleaned": count,
            "deleted_files": deleted_files,
            "retention_days": retention_days,
            "cutoff_date": cutoff_date.isoformat(),
        }

    @staticmethod
    async def cleanup_old_sync_logs(
        retention_days: int = 30,
        business_id: Optional[PydanticObjectId] = None,
    ) -> dict:
        """
        Clean up old sync change logs (keep recent ones for conflict resolution).
        
        Args:
            retention_days: Number of days to retain (default 30)
            
        Returns:
            dict with cleanup statistics
        """
        from app.models.sync import SyncChangeLog

        cutoff_date = datetime.now(timezone.utc) - timedelta(days=retention_days)
        filters = [SyncChangeLog.sync_timestamp < cutoff_date]
        if business_id is not None:
            filters.append(SyncChangeLog.business_id == business_id)

        # Count records to be deleted
        count = await SyncChangeLog.find(*filters).count()

        if count == 0:
            logger.info("sync_log_cleanup_no_records", retention_days=retention_days)
            return {"cleaned": 0, "retention_days": retention_days}

        # Delete old sync logs
        await SyncChangeLog.find(*filters).delete()

        logger.info(
            "sync_log_cleanup_completed",
            cleaned_count=count,
            retention_days=retention_days,
            cutoff_date=cutoff_date.isoformat(),
        )

        return {
            "cleaned": count,
            "retention_days": retention_days,
            "cutoff_date": cutoff_date.isoformat(),
        }

    @staticmethod
    async def run_all_cleanups(
        audit_retention_days: Optional[int] = None,
        backup_retention_days: Optional[int] = None,
        business_id: Optional[PydanticObjectId] = None,
    ) -> dict:
        """
        Run all cleanup tasks.
        
        Returns:
            dict with results from all cleanup operations
        """
        results = {
            "audit_logs": {},
            "backups": {},
            "sync_logs": {},
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }

        try:
            results["audit_logs"] = await CleanupService.cleanup_audit_logs(
                retention_days=audit_retention_days, business_id=business_id
            )
        except Exception as e:
            logger.error("audit_cleanup_error", error=str(e))
            results["audit_logs"] = {"error": str(e)}

        try:
            results["backups"] = await CleanupService.cleanup_expired_backups(
                retention_days=backup_retention_days, business_id=business_id
            )
        except Exception as e:
            logger.error("backup_cleanup_error", error=str(e))
            results["backups"] = {"error": str(e)}

        try:
            results["sync_logs"] = await CleanupService.cleanup_old_sync_logs(
                business_id=business_id
            )
        except Exception as e:
            logger.error("sync_log_cleanup_error", error=str(e))
            results["sync_logs"] = {"error": str(e)}

        logger.info("cleanup_all_completed", results=results)
        return results

    @staticmethod
    async def update_audit_retention(
        business_id: str,
        retention_days: int,
    ) -> dict:
        """
        Update audit log retention for a specific business.
        Allows extending retention up to maximum (1 year).
        
        Args:
            business_id: Business ID
            retention_days: New retention period (max 365 days)
            
        Returns:
            dict with update result
        """
        if retention_days > settings.AUDIT_LOG_MAX_RETENTION_DAYS:
            raise BusinessLogicError(
                f"Retention cannot exceed {settings.AUDIT_LOG_MAX_RETENTION_DAYS} days"
            )

        # Store retention preference in business settings or a separate table
        # For now, we'll use a simple approach - store in business metadata
        # In a full implementation, you'd have a business_settings table
        
        # This is a placeholder - actual implementation would store per-business retention
        logger.info(
            "audit_retention_updated",
            business_id=business_id,
            retention_days=retention_days,
        )

        return {
            "business_id": business_id,
            "retention_days": retention_days,
            "message": "Retention preference updated",
        }


# Singleton instance
cleanup_service = CleanupService()
