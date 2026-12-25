"""Sync service for multi-device synchronization."""
from datetime import datetime, timezone
from typing import List, Optional, Dict, Any, Tuple
from beanie import PydanticObjectId
from beanie.operators import In

from app.core.exceptions import NotFoundError, ValidationError
from app.models.sync import SyncChangeLog, SyncAction
from app.models.device import Device
from app.core.logging import get_logger
from app.schemas.sync import SyncChangeResponse

logger = get_logger(__name__)

class SyncService:
    """Sync service for handling pull/push operations."""

    @staticmethod
    async def pull_changes(
        business_id: str,
        device_id: str,
        cursor: Optional[str] = None,
        entity_types: Optional[List[str]] = None,
        limit: int = 100,
    ) -> Tuple[List[SyncChangeResponse], Optional[str], bool]:
        """Pull changes from server since last sync cursor."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        # Verify device exists and is active
        device = await Device.find_one(
            Device.business_id == business_obj_id,
            Device.device_id == device_id,
            Device.is_active == True,
        )

        if not device:
            raise NotFoundError("Device not found or inactive")

        # Build query
        query = SyncChangeLog.find(
            SyncChangeLog.business_id == business_obj_id,
            SyncChangeLog.entity_id != None,
        )

        # Filter out changes already synced to this device
        if device.sync_cursor:
            # Parse cursor (timestamp format: ISO string)
            try:
                cursor_timestamp = datetime.fromisoformat(device.sync_cursor.replace("Z", "+00:00"))
                query = query.find(SyncChangeLog.sync_timestamp > cursor_timestamp)
            except (ValueError, AttributeError):
                # Invalid cursor, start from beginning
                pass

        # Filter by entity types if specified
        if entity_types:
            query = query.find(In(SyncChangeLog.entity_type, entity_types))

        # Exclude changes made by this device (to avoid circular sync)
        # MongoDB query: $or with device_id null or not equal
        # Note: Beanie doesn't support complex $or directly, so we'll filter after fetching
        changes = await query.sort("+sync_timestamp").limit(limit + 1).to_list()

        # Filter out changes made by this device
        changes = [
            c for c in changes
            if c.device_id is None or c.device_id != device_id
        ]

        # Check if more changes exist
        has_more = len(changes) > limit
        if has_more:
            changes = changes[:limit]

        # Get total count (approximate)
        total_count = len(changes) if not has_more else limit + 1

        # Convert to response format
        change_responses = []
        latest_timestamp = None

        for change in changes:
            change_responses.append(
                SyncChangeResponse(
                    entity_type=change.entity_type,
                    entity_id=str(change.entity_id) if change.entity_id else None,
                    action=change.action.value,
                    data=change.data or {},
                    sync_timestamp=change.sync_timestamp,
                    change_id=str(change.id),
                )
            )
            if not latest_timestamp or change.sync_timestamp > latest_timestamp:
                latest_timestamp = change.sync_timestamp

        # Generate next cursor
        next_cursor = None
        if latest_timestamp:
            next_cursor = latest_timestamp.isoformat()

        # Update device sync cursor
        device.last_sync_at = datetime.now(timezone.utc)
        if next_cursor:
            device.sync_cursor = next_cursor
        await device.save()

        logger.info(
            "sync_pull_completed",
            business_id=business_id,
            device_id=device_id,
            changes_count=len(change_responses),
            total_count=total_count,
        )

        return change_responses, next_cursor, has_more

    @staticmethod
    async def get_sync_status(
        business_id: str,
        device_id: str,
    ) -> Dict[str, Any]:
        """Get sync status for a device."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        # Get device
        device = await Device.find_one(
            Device.business_id == business_obj_id,
            Device.device_id == device_id,
        )

        if not device:
            raise NotFoundError("Device not found")

        # Count pending changes
        query = SyncChangeLog.find(
            SyncChangeLog.business_id == business_obj_id,
        )

        if device.sync_cursor:
            try:
                cursor_timestamp = datetime.fromisoformat(device.sync_cursor.replace("Z", "+00:00"))
                query = query.find(SyncChangeLog.sync_timestamp > cursor_timestamp)
            except (ValueError, AttributeError):
                pass

        # Exclude changes made by this device
        changes = await query.to_list()
        pending_changes = [
            c for c in changes
            if c.device_id is None or c.device_id != device_id
        ]
        pending_count = len(pending_changes)

        return {
            "last_sync_at": device.last_sync_at,
            "sync_cursor": device.sync_cursor,
            "pending_changes_count": pending_count,
            "device_id": device.device_id,
            "is_active": device.is_active,
        }

    @staticmethod
    async def log_change(
        business_id: str,
        entity_type: str,
        entity_id: str,
        action: SyncAction,
        data: Dict[str, Any],
        device_id: Optional[str] = None,
    ):
        """Log a change for sync (called when entities are modified)."""
        try:
            business_obj_id = PydanticObjectId(business_id)
            entity_obj_id = PydanticObjectId(entity_id) if entity_id else None
        except (ValueError, TypeError):
            return

        change_log = SyncChangeLog(
            business_id=business_obj_id,
            device_id=device_id,  # None for server-initiated changes
            entity_type=entity_type,
            entity_id=entity_obj_id,
            action=action,
            data=data,
            sync_timestamp=datetime.now(timezone.utc),
        )
        await change_log.insert()


# Service instance
sync_service = SyncService()
