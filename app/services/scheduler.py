"""Automated task scheduling service."""
from typing import Optional
from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.interval import IntervalTrigger
from apscheduler.triggers.cron import CronTrigger

from app.core.config import get_settings
from app.core.logging import get_logger

settings = get_settings()
logger = get_logger(__name__)

# Global scheduler instance
scheduler: Optional[AsyncIOScheduler] = None


def get_scheduler() -> AsyncIOScheduler:
    """Get or create scheduler instance."""
    global scheduler
    if scheduler is None:
        scheduler = AsyncIOScheduler()
    return scheduler


async def run_cleanup_tasks():
    """Run all cleanup tasks."""
    try:
        from app.services.cleanup import cleanup_service
        
        result = await cleanup_service.run_all_cleanups()
        logger.info("scheduled_cleanup_completed", result=result)
    except Exception as e:
        logger.error("scheduled_cleanup_error", error=str(e), exc_info=True)


async def run_automated_backups():
    """Run automated backups for all active businesses."""
    try:
        from app.services.backup import backup_service
        from app.models.business import Business
        
        # Get all active businesses
        businesses = await Business.find(Business.is_active == True).to_list()
        
        backup_count = 0
        for business in businesses:
            try:
                await backup_service.create_backup(
                    business_id=str(business.id),
                    backup_type="automated",
                )
                backup_count += 1
            except Exception as e:
                logger.error(
                    "automated_backup_error",
                    business_id=str(business.id),
                    error=str(e),
                )
        
        logger.info(
            "scheduled_backups_completed",
            total_businesses=len(businesses),
            backups_created=backup_count,
        )
    except Exception as e:
        logger.error("scheduled_backup_error", error=str(e), exc_info=True)


def start_scheduler():
    """Start the task scheduler."""
    sched = get_scheduler()

    # Retention runs nightly whether or not backups are on.
    if settings.ENABLE_AUDIT_CLEANUP:
        sched.add_job(
            run_cleanup_tasks,
            trigger=CronTrigger(hour=settings.CLEANUP_HOUR_UTC, minute=0, timezone="UTC"),
            id="cleanup_tasks",
            name="Nightly retention (audit logs, backups, sync logs)",
            replace_existing=True,
        )
        logger.info("cleanup_scheduled", hour_utc=settings.CLEANUP_HOUR_UTC)

    if settings.BACKUP_ENABLED:
        sched.add_job(
            run_automated_backups,
            trigger=IntervalTrigger(hours=settings.AUTO_BACKUP_INTERVAL_HOURS),
            id="automated_backups",
            name="Run automated backups for all businesses",
            replace_existing=True,
        )
        logger.info("backup_scheduled", interval_hours=settings.AUTO_BACKUP_INTERVAL_HOURS)

    if not sched.get_jobs():
        logger.info("scheduler_disabled", reason="no jobs enabled")
        return

    sched.start()
    logger.info("scheduler_started")


def stop_scheduler():
    """Stop the task scheduler."""
    global scheduler
    if scheduler and scheduler.running:
        scheduler.shutdown(wait=True)
        scheduler = None
        logger.info("scheduler_stopped")
