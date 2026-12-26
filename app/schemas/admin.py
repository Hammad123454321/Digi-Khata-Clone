"""Admin schemas for request and response validation."""
from typing import Optional, List, Dict, Any
from pydantic import BaseModel, EmailStr, Field


class AdminLoginRequest(BaseModel):
    """Admin login request schema."""
    username: str
    password: str


class AdminLoginResponse(BaseModel):
    """Admin login response schema."""
    access_token: str
    token_type: str = "bearer"
    username: str
    role: str
    expires_in_hours: int


class AdminRevokeEmailRequest(BaseModel):
    """Request to revoke/blacklist an email."""
    email: str = Field(..., description="Email address to blacklist from platform")
    reason: Optional[str] = Field(default=None, description="Administrative reason for revocation")


class AdminToggleStatusRequest(BaseModel):
    """Request to toggle user active status."""
    is_active: bool


class AdminDeleteUserRequest(BaseModel):
    """Request to delete user or business owner."""
    hard_delete: bool = Field(default=False, description="If True, purges documents permanently")
    confirmation_code: Optional[str] = Field(default=None, description="Safety confirmation code e.g. CONFIRM")


class AdminMinBuildRequest(BaseModel):
    """Oldest app build that may still be used."""
    min_build_number: int = Field(..., ge=0)
