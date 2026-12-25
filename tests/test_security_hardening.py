"""OTP and PIN lockouts, per-IP limits, session revocation and the device index."""
from datetime import datetime, timedelta, timezone

import pytest
from bson import ObjectId
from pymongo.errors import DuplicateKeyError

from app.core.config import get_settings
from app.core.migrations import prepare_device_indexes
from app.core.redis_client import get_redis
from app.core.security import get_password_hash
from app.models.device import Device

settings = get_settings()

EMAIL = "test_fixture_user@example.com"
DEVICE_ID = "hardening-test-device"


@pytest.fixture(autouse=True)
async def clean_redis_state(test_user):
    async def wipe():
        redis = await get_redis()
        keys = [
            f"otp:{EMAIL}",
            f"otp_fail:{EMAIL}",
            f"otp_lock:{EMAIL}",
            f"otp_rate_limit:{EMAIL}",
            f"pin_fail:{test_user.id}",
            f"pin_lock:{test_user.id}",
        ]
        keys += [key async for key in redis.scan_iter("rate_limit:auth_*")]
        await redis.delete(*keys)

    await wipe()
    yield
    await wipe()
    await Device.find(Device.device_id == DEVICE_ID).delete()


async def _verify(client, otp, device_id=None):
    body = {"email": EMAIL, "otp": otp}
    if device_id:
        body["device_id"] = device_id
    return await client.post("/api/v1/auth/verify-otp", json=body)


@pytest.mark.asyncio
async def test_wrong_codes_lock_the_email_even_for_the_right_code(client):
    redis = await get_redis()
    await redis.setex(f"otp:{EMAIL}", 600, "123456")

    for _ in range(settings.OTP_VERIFY_MAX_FAILURES - 1):
        assert (await _verify(client, "000000")).status_code == 401
    assert (await _verify(client, "000000")).status_code == 429

    response = await _verify(client, "123456")
    assert response.status_code == 429
    assert await redis.get(f"otp:{EMAIL}") is None


@pytest.mark.asyncio
async def test_locked_email_cannot_request_a_new_code(client):
    redis = await get_redis()
    await redis.setex(f"otp_lock:{EMAIL}", 900, "1")

    response = await client.post("/api/v1/auth/request-otp", json={"email": EMAIL})
    assert response.status_code == 429


@pytest.mark.asyncio
async def test_request_otp_is_limited_per_ip(client):
    redis = await get_redis()
    await redis.setex("rate_limit:auth_request_otp:127.0.0.1:3600", 3600, 60)

    response = await client.post("/api/v1/auth/request-otp", json={"email": EMAIL})
    assert response.status_code == 429


@pytest.mark.asyncio
async def test_wrong_pins_lock_verification(client, test_user, auth_headers):
    test_user.pin_hash = get_password_hash("4321")
    await test_user.save()

    for _ in range(settings.OTP_VERIFY_MAX_FAILURES):
        response = await client.post(
            "/api/v1/auth/verify-pin", json={"pin": "0000"}, headers=auth_headers
        )
        assert response.status_code == 401

    response = await client.post(
        "/api/v1/auth/verify-pin", json={"pin": "4321"}, headers=auth_headers
    )
    assert response.status_code == 429


@pytest.mark.asyncio
async def test_logout_revokes_the_access_token_and_the_device(client, test_business):
    redis = await get_redis()
    await redis.setex(f"otp:{EMAIL}", 600, "123456")
    tokens = (await _verify(client, "123456", device_id=DEVICE_ID)).json()
    headers = {
        "Authorization": f"Bearer {tokens['access_token']}",
        "X-Business-Id": str(test_business.id),
    }

    assert (await client.get("/api/v1/auth/me/permissions", headers=headers)).status_code == 200
    device = await Device.find_one(
        Device.business_id == test_business.id, Device.device_id == DEVICE_ID
    )
    assert device is not None and device.is_active

    response = await client.post(
        "/api/v1/auth/logout",
        json={"refresh_token": tokens["refresh_token"], "device_id": DEVICE_ID},
        headers=headers,
    )
    assert response.status_code == 200

    assert (await client.get("/api/v1/auth/me/permissions", headers=headers)).status_code == 401
    device = await Device.get(device.id)
    assert device.is_active is False


@pytest.mark.asyncio
async def test_device_index_migration_dedupes_and_allows_one_phone_in_two_businesses():
    collection = Device.get_motor_collection()
    business, other_business, user = ObjectId(), ObjectId(), ObjectId()
    now = datetime.now(timezone.utc)
    try:
        # Simulate a legacy database: no unique compound index, duplicate rows.
        await collection.drop_index("business_id_1_device_id_1")
        await collection.create_index([("business_id", 1), ("device_id", 1)])
        await collection.insert_many(
            [
                {"business_id": business, "user_id": user, "device_id": DEVICE_ID,
                 "updated_at": now - timedelta(days=1), "device_name": "old"},
                {"business_id": business, "user_id": user, "device_id": DEVICE_ID,
                 "updated_at": now, "device_name": "new"},
            ]
        )

        await prepare_device_indexes(collection.database)
        await collection.create_index(
            [("business_id", 1), ("device_id", 1)], unique=True
        )

        rows = await collection.find({"device_id": DEVICE_ID}).to_list(None)
        assert [row["device_name"] for row in rows] == ["new"]

        await collection.insert_one(
            {"business_id": other_business, "user_id": user, "device_id": DEVICE_ID}
        )
        with pytest.raises(DuplicateKeyError):
            await collection.insert_one(
                {"business_id": business, "user_id": user, "device_id": DEVICE_ID}
            )
    finally:
        await collection.delete_many({"device_id": DEVICE_ID})
        indexes = await collection.index_information()
        if not indexes.get("business_id_1_device_id_1", {}).get("unique"):
            await prepare_device_indexes(collection.database)
            await collection.create_index(
                [("business_id", 1), ("device_id", 1)], unique=True
            )
