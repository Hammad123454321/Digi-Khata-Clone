"""Device endpoints."""
from typing import List
from fastapi import APIRouter, Depends

from app.api.dependencies import get_current_user, get_current_business
from app.models.user import User
from app.models.business import Business
from app.schemas.device import DevicePairRequest, DeviceResponse, DevicePairingTokenResponse
from app.services.device import device_service

router = APIRouter(prefix="/devices", tags=["Devices"])


@router.get("/pairing-token", response_model=DevicePairingTokenResponse)
async def generate_pairing_token(
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
):
    """Generate QR code pairing token."""
    return await device_service.generate_pairing_token(str(current_business.id), str(current_user.id))


@router.post("/pair", response_model=DeviceResponse, status_code=201)
async def pair_device(
    data: DevicePairRequest,
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
):
    """Pair a device using QR code token."""
    device = await device_service.pair_device(
        business_id=str(current_business.id),
        user_id=str(current_user.id),
        device_id=data.device_id,
        pairing_token=data.pairing_token,
        device_name=data.device_name,
        device_type=data.device_type,
    )
    return DeviceResponse(
        id=str(device.id),
        device_id=device.device_id,
        device_name=device.device_name,
        device_type=device.device_type,
        is_active=device.is_active,
        last_sync_at=device.last_sync_at,
        created_at=device.created_at,
    )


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
