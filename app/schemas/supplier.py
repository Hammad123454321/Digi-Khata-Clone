"""Supplier schemas."""
from datetime import datetime
from typing import Optional, List
from decimal import Decimal
from pydantic import BaseModel, Field


class SupplierCreate(BaseModel):
    """Supplier creation schema."""

    name: str = Field(..., min_length=1, max_length=255)
    phone: Optional[str] = Field(None, max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = None


class SupplierUpdate(BaseModel):
    """Supplier update schema: only the fields sent change."""

    name: Optional[str] = Field(None, min_length=1, max_length=255)
    phone: Optional[str] = Field(None, max_length=20)
    email: Optional[str] = Field(None, max_length=255)
    address: Optional[str] = None


class SupplierResponse(BaseModel):
    """Supplier response schema."""

    id: str
    name: str
    phone: Optional[str]
    email: Optional[str]
    address: Optional[str]
    is_active: bool
    balance: Optional[Decimal] = None

    class Config:
        from_attributes = True


class SupplierTransactionResponse(BaseModel):
    """Supplier transaction (ledger entry) response schema."""

    id: str
    supplier_id: str
    transaction_type: str
    amount: Decimal
    date: datetime
    reference_id: Optional[str] = None
    reference_type: Optional[str] = None
    remarks: Optional[str] = None
    created_at: Optional[datetime] = None

    class Config:
        from_attributes = True


class SupplierPaymentCreate(BaseModel):
    """Supplier payment creation schema."""

    amount: Decimal = Field(..., gt=0, description="Payment amount must be positive")
    date: datetime
    remarks: Optional[str] = None
    payment_mode: str = Field("cash", pattern="^(cash|bank)$")
    bank_account_id: Optional[str] = Field(None, description="Required when payment_mode is bank")


class SupplierPurchaseItem(BaseModel):
    """Supplier purchase item schema."""

    item_id: str = Field(..., description="Item ID")
    quantity: Decimal = Field(..., gt=0, description="Quantity must be positive")
    unit_price: Optional[Decimal] = Field(None, gt=0, description="Unit price must be positive if provided")


class SupplierPurchaseCreate(BaseModel):
    """Supplier purchase creation schema."""

    amount: Decimal = Field(..., gt=0, description="Purchase amount must be positive")
    date: datetime
    items: Optional[List[SupplierPurchaseItem]] = Field(None, description="List of items purchased")
    remarks: Optional[str] = None
