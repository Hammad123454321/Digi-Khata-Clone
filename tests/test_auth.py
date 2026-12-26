"""Tests for authentication endpoints."""
import uuid

import pytest
from httpx import AsyncClient


@pytest.mark.asyncio
async def test_request_otp(client: AsyncClient):
    """Test OTP request endpoint."""
    # Unique address: OTP requests are rate limited per email in Redis.
    response = await client.post(
        "/api/v1/auth/request-otp",
        json={"email": f"otp_{uuid.uuid4().hex[:10]}@example.com"},
    )
    assert response.status_code == 200
    data = response.json()
    assert "message" in data
    assert "expires_in_minutes" in data


@pytest.mark.asyncio
async def test_request_otp_invalid_email(client: AsyncClient):
    """OTP request with a malformed email is rejected."""
    response = await client.post(
        "/api/v1/auth/request-otp",
        json={"email": "invalid"},
    )
    assert response.status_code == 422


@pytest.mark.asyncio
async def test_verify_otp_invalid(client: AsyncClient):
    """Test OTP verification with invalid OTP."""
    email = f"otp_{uuid.uuid4().hex[:10]}@example.com"
    await client.post(
        "/api/v1/auth/request-otp",
        json={"email": email},
    )
    
    # Try to verify with wrong OTP
    response = await client.post(
        "/api/v1/auth/verify-otp",
        json={
            "email": email,
            "otp": "000000",
            "device_id": "test-device",
            "device_name": "Test Device",
        },
    )
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_refresh_token_invalid(client: AsyncClient):
    """Test refresh token with invalid token."""
    response = await client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": "invalid-token"},
    )
    assert response.status_code == 401







@pytest.mark.asyncio
async def test_validation_error_does_not_echo_submitted_values(client: AsyncClient):
    """422 responses describe the problem without echoing what was sent."""
    response = await client.post(
        "/api/v1/auth/verify-otp",
        json={"email": "echo@example.com", "otp": "9"},
    )
    assert response.status_code == 422
    errors = response.json()["detail"]
    assert errors and all("input" not in error for error in errors)
    assert errors[0]["msg"]
