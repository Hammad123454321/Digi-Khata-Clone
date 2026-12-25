"""Device endpoints."""
from typing import List
from fastapi import APIRouter, Depends

from app.api.dependencies import get_current_business
from app.models.business import Business
from app.schemas.device import DeviceResponse
from app.services.device import device_service

router = APIRouter(prefix="/devices", tags=["Devices"])


@router.get("", response_model=List[DeviceResponse])
async def list_devices(
    current_business: Business = Depends(get_current_business),
):
    """List all devices for business."""
    devices = await device_service.list_devices(str(current_business.id))
    return [
        DeviceResponse(
            id=str(d.id),
            device_id=d.device_id,
            device_name=d.device_name,
            device_type=d.device_type,
            is_active=d.is_active,
            last_sync_at=d.last_sync_at,
            created_at=d.created_at,
        )
        for d in devices
    ]


@router.post("/{device_id}/revoke", status_code=200)
@router.delete("/{device_id}", status_code=200)
async def revoke_device(
    device_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Revoke a device."""
    await device_service.revoke_device(device_id, str(current_business.id))
    return {"message": "Device revoked"}
