"""Device model for multi-device support."""
from datetime import datetime, timezone
from typing import Optional
from pydantic import Field
from beanie import Indexed, PydanticObjectId
from pymongo import ASCENDING, IndexModel

from app.models.base import BaseModel


class Device(BaseModel):
    """Device model for multi-device sync."""

    business_id: Indexed(PydanticObjectId, )
    user_id: Indexed(PydanticObjectId, )
    device_id: Indexed(str, )  # Unique per business, see Settings.indexes
    device_name: Optional[str] = None
    device_type: Optional[str] = None  # android, ios, web
    fcm_token: Optional[str] = None  # For push notifications
    is_active: bool = Field(default=True)
    last_sync_at: Optional[datetime] = None
    sync_cursor: Optional[str] = None  # For incremental sync
    pairing_token: Optional[Indexed(str, )] = None  # For QR code pairing
    pairing_token_expires_at: Optional[datetime] = None

    class Settings:
        name = "devices"
        indexes = [
            [("business_id", 1)],
            [("user_id", 1)],
            [("device_id", 1)],
            IndexModel(
                [("business_id", ASCENDING), ("device_id", ASCENDING)],
                unique=True,
            ),
        ]
