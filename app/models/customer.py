"""Customer models."""
from datetime import datetime, timezone
from typing import ClassVar, Optional
from decimal import Decimal
from pydantic import Field
from beanie import Indexed, PydanticObjectId
from pymongo import IndexModel

from app.models.base import BaseModel, SyncTracked
from app.core.security import encrypt_data, decrypt_data, phone_lookup_hash


class Customer(SyncTracked, BaseModel):
    """Customer model."""

    sync_entity: ClassVar[str] = "customer"

    business_id: Indexed(PydanticObjectId, )
    name: Indexed(str, )
    phone: Optional[str] = Field(default=None)  # Encrypted phone
    phone_hash: Optional[str] = None  # Keyed hash of the number, for exact search
    email: Optional[str] = Field(default=None)  # Encrypted email
    address: Optional[str] = None
    is_active: bool = Field(default=True)

    class Settings:
        name = "customers"
        indexes = [
            [("business_id", 1), ("phone_hash", 1)],
            [("business_id", 1)],
            [("name", 1)],
            [("business_id", 1), ("name", 1)],
            [("business_id", 1), ("is_active", 1)],
        ]

    def set_phone(self, phone: str) -> None:
        """Set encrypted phone."""
        if phone:
            self.phone = encrypt_data(phone)
            self.phone_hash = phone_lookup_hash(phone)
    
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


class CustomerTransaction(SyncTracked, BaseModel):
    """Customer transaction model (ledger-style for credit tracking)."""

    sync_entity: ClassVar[str] = "customer_transaction"

    business_id: Indexed(PydanticObjectId, )
    customer_id: Indexed(PydanticObjectId, )
    transaction_type: Indexed(str, )  # credit, payment, adjustment
    amount: Decimal
    date: Indexed(datetime, )
    reference_id: Optional[PydanticObjectId] = None  # Reference to invoice, payment, etc.
    reference_type: Optional[str] = None  # invoice, payment, manual, etc.
    client_request_id: Optional[str] = None  # Idempotency key from client for create-payment retries
    remarks: Optional[str] = None
    payment_mode: str = Field(default="cash")  # cash or bank, for payments
    bank_account_id: Optional[PydanticObjectId] = None  # set when paid through a bank
    created_by_user_id: Optional[PydanticObjectId] = None

    class Settings:
        name = "customer_transactions"
        indexes = [
            [("business_id", 1)],
            [("customer_id", 1)],
            [("date", 1)],
            [("business_id", 1), ("customer_id", 1), ("date", 1)],
            [("business_id", 1), ("transaction_type", 1), ("date", 1)],
            IndexModel(
                [("business_id", 1), ("customer_id", 1), ("client_request_id", 1)],
                unique=True,
                partialFilterExpression={"client_request_id": {"$type": "string"}},
            ),
        ]


class CustomerBalance(SyncTracked, BaseModel):
    """Customer balance snapshot."""

    sync_entity: ClassVar[str] = "customer"
    sync_as_update: ClassVar[bool] = True

    def sync_target(self):
        return self.customer_id

    business_id: Indexed(PydanticObjectId, )
    customer_id: Indexed(PydanticObjectId, )
    balance: Decimal = Field(default=Decimal("0.00"))
    last_transaction_date: Optional[datetime] = None

    class Settings:
        name = "customer_balances"
        indexes = [
            [("business_id", 1), ("customer_id", 1)],  # Unique constraint
        ]
