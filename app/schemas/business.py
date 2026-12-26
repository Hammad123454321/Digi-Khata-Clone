"""Business schemas."""
from typing import Optional, Dict
from pydantic import BaseModel, Field, field_validator, model_validator

from app.models.business import BusinessTypeEnum
from app.core.phone import normalize_phone_number
from app.core.exceptions import ValidationError
from app.core.timezones import DEFAULT_TIMEZONE, validate_timezone


class BusinessCreate(BaseModel):
    """Business creation schema."""

    name: str = Field(..., min_length=1, max_length=255)
    phone: Optional[str] = Field(None, min_length=10, max_length=20)
    owner_name: Optional[str] = Field(None, max_length=255)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = None
    area: Optional[str] = None
    city: Optional[str] = None
    business_category: Optional[str] = Field(None, max_length=255)
    language_preference: str = Field(default="en", pattern="^(en|ur|ar)$")
    max_devices: int = Field(default=3, ge=1, le=10)
    business_type: BusinessTypeEnum = Field(default=BusinessTypeEnum.OTHER)
    custom_business_type: Optional[str] = None  # Required if business_type is OTHER
    timezone: str = Field(default=DEFAULT_TIMEZONE, max_length=64)

    _check_timezone = field_validator("timezone")(validate_timezone)

    @model_validator(mode="before")
    @classmethod
    def normalize_phone(cls, data):
        if isinstance(data, dict) and data.get("phone"):
            try:
                data["phone"] = normalize_phone_number(data["phone"])
            except ValidationError as exc:
                raise ValueError("Invalid phone number format") from exc
        return data

    @model_validator(mode="after")
    def validate_custom_business_type(self):
        if self.business_type == BusinessTypeEnum.OTHER:
            if not self.custom_business_type or not self.custom_business_type.strip():
                raise ValueError("custom_business_type is required when business_type is 'other'")
        return self


class BusinessUpdate(BaseModel):
    """Business update schema."""

    name: Optional[str] = Field(None, min_length=1, max_length=255)
    owner_name: Optional[str] = Field(None, max_length=255)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = None
    area: Optional[str] = None
    city: Optional[str] = None
    business_category: Optional[str] = Field(None, max_length=255)
    language_preference: Optional[str] = Field(None, pattern="^(en|ur|ar)$")
    max_devices: Optional[int] = Field(None, ge=1, le=10)
    timezone: Optional[str] = Field(None, max_length=64)

    @field_validator("timezone")
    @classmethod
    def _check_timezone(cls, value: Optional[str]) -> Optional[str]:
        return None if value is None else validate_timezone(value)


class BusinessResponse(BaseModel):
    """Business response schema."""

    id: str
    name: str
    phone: Optional[str]
    owner_name: Optional[str]
    email: Optional[str]
    address: Optional[str]
    area: Optional[str]
    city: Optional[str]
    business_category: Optional[str]
    is_active: bool
    language_preference: str
    max_devices: int
    business_type: BusinessTypeEnum
    custom_business_type: Optional[str] = None
    timezone: str = DEFAULT_TIMEZONE
    legacy_role: Optional[str] = None
    role_id: Optional[str] = None
    role_name: Optional[str] = None
    permissions: Optional[Dict[str, str]] = None

    class Config:
        from_attributes = True
