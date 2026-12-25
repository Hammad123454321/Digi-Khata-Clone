"""Device registration and the device list."""
from datetime import datetime, timezone
from urllib.parse import quote

import pytest

from app.models.device import Device


@pytest.mark.asyncio
async def test_first_sync_registers_device_name_and_type(client, test_business, auth_headers):
    headers = {
        **auth_headers,
        "X-Business-Id": str(test_business.id),
        "X-Device-Id": "sync-device-name-test",
        "X-Device-Name": quote("Ali’s Pixel 8"),
        "X-Device-Type": "android",
    }
    try:
        response = await client.get("/api/v1/sync/status", headers=headers)
        assert response.status_code == 200

        device = await Device.find_one(
            Device.business_id == test_business.id,
            Device.device_id == "sync-device-name-test",
        )
        assert device is not None
        assert device.device_name == "Ali’s Pixel 8"
        assert device.device_type == "android"
    finally:
        await Device.find(Device.device_id == "sync-device-name-test").delete()


@pytest.mark.asyncio
async def test_sync_fills_in_an_unnamed_device_and_ignores_unknown_types(
    client, test_business, auth_headers, test_user
):
    await Device(
        business_id=test_business.id,
        user_id=test_user.id,
        device_id="sync-device-unnamed",
        device_name="Unknown Device",
    ).insert()
    headers = {
        **auth_headers,
        "X-Business-Id": str(test_business.id),
        "X-Device-Id": "sync-device-unnamed",
        "X-Device-Name": "Pixel",
        "X-Device-Type": "toaster",
    }
    try:
        response = await client.get("/api/v1/sync/status", headers=headers)
        assert response.status_code == 200

        device = await Device.find_one(Device.device_id == "sync-device-unnamed")
        assert device.device_name == "Pixel"
        assert device.device_type is None
    finally:
        await Device.find(Device.device_id == "sync-device-unnamed").delete()


@pytest.mark.asyncio
async def test_device_list_times_carry_a_utc_offset(client, test_business, auth_headers, test_user):
    await Device(
        business_id=test_business.id,
        user_id=test_user.id,
        device_id="device-list-utc",
        last_sync_at=datetime(2026, 12, 25, 18, 44, tzinfo=timezone.utc),
    ).insert()
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    try:
        response = await client.get("/api/v1/devices", headers=headers)
        assert response.status_code == 200
        (device,) = [d for d in response.json() if d["device_id"] == "device-list-utc"]
        assert device["last_sync_at"] == "2026-12-25T18:44:00+00:00"
        assert device["created_at"].endswith("+00:00")
    finally:
        await Device.find(Device.device_id == "device-list-utc").delete()


@pytest.mark.asyncio
async def test_qr_pairing_endpoints_are_gone(client, test_business, auth_headers):
    """Devices join by signing in with the account's email; there is no pairing token."""
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    response = await client.get("/api/v1/devices/pairing-token", headers=headers)
    assert response.status_code in (404, 405)
    response = await client.post(
        "/api/v1/devices/pair",
        json={"device_id": "x", "pairing_token": "y"},
        headers=headers,
    )
    assert response.status_code in (404, 405)
