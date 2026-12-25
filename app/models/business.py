"""Business model."""
from typing import Optional
from datetime import datetime
import enum
from pydantic import Field
from beanie import Indexed, PydanticObjectId

from app.models.base import BaseModel
from app.core.security import encrypt_data, decrypt_data
from app.core.timezones import DEFAULT_TIMEZONE


class BusinessTypeEnum(str, enum.Enum):
    RETAIL_SHOP = "retail_shop"
    WHOLESALE = "wholesale"
    DISTRIBUTOR = "distributor"
    SERVICES = "services"
    MANUFACTURING = "manufacturing"
    RESTAURANT_FOOD = "restaurant_food"
    OTHER = "other"


class Business(BaseModel):
    """Business/tenant model."""

    name: Indexed(str)
    phone: Optional[str] = Field(default=None)  # Keep unencrypted for lookups
    # The user who created the business. One owner may not register two
    # businesses under the same phone; different owners may share one.
    owner_user_id: Optional[PydanticObjectId] = None
    owner_name: Optional[str] = None
    email: Optional[str] = Field(default=None)  # Encrypted email
    address: Optional[str] = None
    area: Optional[str] = None
    city: Optional[str] = None
    business_category: Optional[str] = None
    is_active: bool = Field(default=True)
    language_preference: str = Field(default="en")  # en, ur, ar
    max_devices: int = Field(default=3)
    business_type: BusinessTypeEnum = Field(default=BusinessTypeEnum.OTHER)
    custom_business_type: Optional[str] = None  # For "Other" option
    # IANA zone for deciding what "today" is for this business (see app.core.timezones).
    timezone: str = Field(default=DEFAULT_TIMEZONE)
    deleted_at: Optional[datetime] = None

    class Settings:
        name = "businesses"
        indexes = [
            [("name", 1)],
            [("phone", 1)],
            [("is_active", 1)],
        ]

    def set_email(self, email: str) -> None:
        """Set encrypted email; an empty value removes it."""
        self.email = encrypt_data(email) if email else None
    
    def get_email(self) -> Optional[str]:
        """Get decrypted email."""
        if self.email:
            return decrypt_data(self.email)
        return None
