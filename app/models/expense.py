"""Expense models."""
from datetime import datetime, timezone
from typing import ClassVar, Optional
import enum
from decimal import Decimal
from pydantic import Field
from beanie import Indexed, PydanticObjectId

from app.models.base import BaseModel, SyncTracked


class PaymentMode(str, enum.Enum):
    """Payment mode enumeration."""

    CASH = "cash"
    BANK = "bank"


class ExpenseCategory(SyncTracked, BaseModel):
    """Expense category model."""

    sync_entity: ClassVar[str] = "expense_category"

    business_id: Indexed(PydanticObjectId, )
    name: Indexed(str, )
    description: Optional[str] = None
    is_active: bool = Field(default=True)

    class Settings:
        name = "expense_categories"
        indexes = [
            [("business_id", 1)],
            [("name", 1)],
            [("business_id", 1), ("name", 1)],
            [("business_id", 1), ("is_active", 1)],
        ]


class Expense(SyncTracked, BaseModel):
    """Expense model."""

    sync_entity: ClassVar[str] = "expense"

    business_id: Indexed(PydanticObjectId, )
    category_id: Optional[Indexed(PydanticObjectId, )] = None
    amount: Decimal
    date: Indexed(datetime, )
    payment_mode: PaymentMode
    bank_account_id: Optional[PydanticObjectId] = None  # set when paid through a bank
    description: Optional[str] = None
    reference_id: Optional[PydanticObjectId] = None  # Reference to bank transaction, etc.
    reference_type: Optional[str] = None
    created_by_user_id: Optional[PydanticObjectId] = None

    class Settings:
        name = "expenses"
        indexes = [
            [("business_id", 1)],
            [("date", 1)],
            [("business_id", 1), ("date", 1)],
            [("business_id", 1), ("category_id", 1), ("date", 1)],
            [("business_id", 1), ("payment_mode", 1), ("date", 1)],
        ]
