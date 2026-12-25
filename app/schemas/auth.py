"""Authentication schemas."""
from typing import Optional
from pydantic import BaseModel, EmailStr, Field


class OTPRequest(BaseModel):
    """OTP request schema."""

    email: EmailStr = Field(..., description="Email address")


class OTPVerify(BaseModel):
    """OTP verification schema."""

    email: EmailStr = Field(..., description="Email address")
    otp: str = Field(..., min_length=4, max_length=10)
    device_id: Optional[str] = Field(None, description="Unique device identifier")
    device_name: Optional[str] = Field(None, description="Device name")


class TokenRefresh(BaseModel):
    """Token refresh schema."""

    refresh_token: str = Field(..., description="Refresh token")
    device_id: Optional[str] = Field(
        default=None,
        description="Current device identifier for device-scoped sessions",
    )


class LogoutRequest(BaseModel):
    """Logout schema."""

    refresh_token: str = Field(..., description="Refresh token")
    device_id: Optional[str] = Field(
        default=None,
        description="Current device identifier for device-scoped sessions",
    )


class PINSet(BaseModel):
    """PIN set schema."""

    pin: str = Field(..., min_length=4, max_length=10, description="PIN code")


class PINVerify(BaseModel):
    """PIN verify schema."""

    pin: str = Field(..., min_length=4, max_length=10, description="PIN code")


class TokenResponse(BaseModel):
    """Token response schema."""

    access_token: str
    refresh_token: Optional[str] = None
    token_type: str = "bearer"
    user: dict
    businesses: Optional[list] = None
    device: Optional[dict] = None
    language_preference: str = "en"
    default_business_id: Optional[str] = None



class NameUpdate(BaseModel):
    """The signed-in user's own name."""

    name: str = Field(..., min_length=1, max_length=255)
