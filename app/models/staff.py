"""Staff models."""
from datetime import datetime, timezone
from typing import ClassVar, Optional
from decimal import Decimal
from pydantic import Field
from beanie import Indexed, PydanticObjectId

from app.models.base import BaseModel, SyncTracked
from app.core.security import encrypt_data, decrypt_data


class Staff(SyncTracked, BaseModel):
    """Staff model."""

    sync_entity: ClassVar[str] = "staff"

    business_id: Indexed(PydanticObjectId, )
    name: Indexed(str, )
    phone: Optional[str] = Field(default=None)  # Encrypted phone
    email: Optional[str] = Field(default=None)  # Encrypted email
    role: Optional[str] = None
    address: Optional[str] = None
    is_active: bool = Field(default=True)

    class Settings:
        name = "staff"
        indexes = [
            [("business_id", 1)],
            [("name", 1)],
            [("business_id", 1), ("name", 1)],
            [("business_id", 1), ("is_active", 1)],
        ]

    def set_phone(self, phone: str) -> None:
        """Set encrypted phone."""
        if phone:
            self.phone = encrypt_data(phone)
    
    def get_phone(self) -> Optional[str]:
        """Get decrypted phone."""
        if self.phone:
            return decrypt_data(self.phone)
        return None
    
    def set_email(self, email: str) -> None:
        """Set encrypted email."""
        if email:
            self.email = encrypt_data(email)
    
    def get_email(self) -> Optional[str]:
        """Get decrypted email."""
        if self.email:
            return decrypt_data(self.email)
        return None


class StaffSalary(SyncTracked, BaseModel):
    """Staff salary record model."""

    sync_entity: ClassVar[str] = "staff_salary"

    business_id: Indexed(PydanticObjectId, )
    staff_id: Indexed(PydanticObjectId, )
    amount: Decimal
    date: Indexed(datetime, )
    payment_mode: Indexed(str, )  # cash, bank
    bank_account_id: Optional[PydanticObjectId] = None  # set when paid through a bank
    remarks: Optional[str] = None
    reference_id: Optional[PydanticObjectId] = None  # Reference to bank transaction, etc.
    reference_type: Optional[str] = None
    created_by_user_id: Optional[PydanticObjectId] = None

    class Settings:
        name = "staff_salaries"
        indexes = [
            [("business_id", 1)],
            [("staff_id", 1)],
            [("date", 1)],
            [("business_id", 1), ("staff_id", 1), ("date", 1)],
            [("business_id", 1), ("date", 1)],
        ]
