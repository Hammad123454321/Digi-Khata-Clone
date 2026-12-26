"""Device schemas."""
from datetime import datetime, timezone
from typing import Optional
from pydantic import BaseModel, field_serializer


class DeviceResponse(BaseModel):
    """Device response schema."""

    id: str
    device_id: str
    device_name: Optional[str]
    device_type: Optional[str]
    is_active: bool
    last_sync_at: Optional[datetime]
    created_at: datetime

    class Config:
        from_attributes = True

    @field_serializer("last_sync_at", "created_at")
    def _as_utc(self, value: Optional[datetime]) -> Optional[str]:
        # MongoDB hands back naive datetimes that hold UTC; without an offset
        # clients read them as local time.
        if value is None:
            return None
        if value.tzinfo is None:
            value = value.replace(tzinfo=timezone.utc)
        return value.isoformat()
