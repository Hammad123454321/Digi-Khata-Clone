"""Device service."""
from datetime import datetime, timezone
from typing import Optional
from beanie import PydanticObjectId

from app.core.exceptions import NotFoundError, ValidationError
from app.models.device import Device
from app.core.redis_client import get_redis
from app.services.auth import AuthService
from app.core.logging import get_logger

logger = get_logger(__name__)


class DeviceService:
    """Device management service."""

    @staticmethod
    async def register_device(
        business_id: PydanticObjectId,
        user_id: PydanticObjectId,
        device_id: str,
        device_name: Optional[str] = None,
        device_type: Optional[str] = None,
        reactivate: bool = True,
    ) -> Optional[Device]:
        """Ensure this device is registered for the business.

        A revoked device is only brought back when ``reactivate`` is set (a fresh
        OTP login). Returns None when the device exists but stays revoked.
        """
        now = datetime.now(timezone.utc)
        device = await Device.find_one(
            Device.device_id == device_id,
            Device.business_id == business_id,
        )
        if device:
            if not device.is_active and not reactivate:
                return None
            device.is_active = True
            device.last_sync_at = now
            if device_name:
                device.device_name = device_name
            if device_type:
                device.device_type = device_type
            await device.save()
            return device

        device = Device(
            business_id=business_id,
            user_id=user_id,
            device_id=device_id,
            device_name=device_name or "Unknown Device",
            device_type=device_type,
            is_active=True,
            last_sync_at=now,
        )
        await device.insert()
        return device

    @staticmethod
    async def list_devices(business_id: str) -> list[Device]:
        """List all devices for a business."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        devices = await Device.find(
            Device.business_id == business_obj_id,
            Device.is_active == True,
        ).sort("-last_sync_at").to_list()
        return devices

    @staticmethod
    async def revoke_device(device_id: str, business_id: str) -> None:
        """Revoke a device (immediate effect)."""
        try:
            device_obj_id = PydanticObjectId(device_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Device not found")

        device = await Device.find_one(
            Device.id == device_obj_id,
            Device.business_id == business_obj_id,
        )

        if not device:
            raise NotFoundError("Device not found")

        device.is_active = False
        await device.save()
        sessions_revoked = await DeviceService._revoke_device_sessions(
            str(device.user_id), device.device_id
        )

        logger.info(
            "device_revoked",
            business_id=business_id,
            device_id=device_id,
            sessions_revoked=sessions_revoked,
        )

    @staticmethod
    async def _revoke_device_sessions(user_id: str, device_id: str) -> int:
        """Delete the refresh sessions issued to this device so it is signed out.

        Access tokens are checked against their session on every request, so
        the device loses access on its next call.
        """
        redis = await get_redis()
        revoked = 0
        cursor = 0
        while True:
            cursor, keys = await redis.scan(
                cursor=cursor, match=f"refresh_session:{user_id}:*", count=100
            )
            for key in keys:
                payload = AuthService._parse_session_payload(await redis.get(key))
                if payload.get("device_id") == device_id:
                    revoked += await redis.delete(key)
            if not cursor or cursor in ("0", b"0"):
                break
        return revoked


# Singleton instance
device_service = DeviceService()
