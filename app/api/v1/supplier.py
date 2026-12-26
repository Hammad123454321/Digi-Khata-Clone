"""Supplier endpoints."""
from typing import List, Optional
from decimal import Decimal
from fastapi import APIRouter, Depends, Query

from app.api.dependencies import get_current_user, get_current_business
from app.models.user import User
from app.models.business import Business
from app.models.supplier import SupplierBalance
from app.schemas.supplier import (
    SupplierCreate,
    SupplierUpdate,
    SupplierResponse,
    SupplierPaymentCreate,
    SupplierPurchaseCreate,
    SupplierTransactionResponse,
)
from app.services.supplier import supplier_service
from app.services.parties import archive_party, party_balance, restore_party, update_party
from datetime import datetime

router = APIRouter(prefix="/suppliers", tags=["Suppliers"])


@router.post("", response_model=SupplierResponse, status_code=201)
async def create_supplier(
    data: SupplierCreate,
    current_business: Business = Depends(get_current_business),
):
    """Create a new supplier."""
    supplier = await supplier_service.create_supplier(
        business_id=str(current_business.id),
        name=data.name,
        phone=data.phone,
        email=data.email,
        address=data.address,
    )
    # Convert ObjectId to string for response
    return SupplierResponse(
        id=str(supplier.id),
        name=supplier.name,
        phone=supplier.get_phone() if hasattr(supplier, 'get_phone') else supplier.phone,
        email=supplier.get_email() if hasattr(supplier, 'get_email') else supplier.email,
        address=supplier.address,
        is_active=supplier.is_active,
        balance=None,
    )


@router.get("", response_model=List[SupplierResponse])
async def list_suppliers(
    is_active: Optional[bool] = Query(None),
    search: Optional[str] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    current_business: Business = Depends(get_current_business),
):
    """List suppliers."""
    suppliers, balance_map = await supplier_service.list_suppliers(
        business_id=str(current_business.id),
        is_active=is_active,
        search=search,
        limit=limit,
        offset=offset,
    )
    # Convert ObjectIds to strings for response
    return [
        SupplierResponse(
            id=str(s.id),
            name=s.name,
            phone=s.get_phone() if hasattr(s, 'get_phone') else s.phone,
            email=s.get_email() if hasattr(s, 'get_email') else s.email,
            address=s.address,
            is_active=s.is_active,
            balance=balance_map.get(s.id, Decimal("0.00")),
        )
        for s in suppliers
    ]


@router.get("/{supplier_id}", response_model=SupplierResponse)
async def get_supplier(
    supplier_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Get supplier details."""
    supplier = await supplier_service.get_supplier(supplier_id, str(current_business.id))
    
    # Add balance
    balance = await SupplierBalance.find_one(
        SupplierBalance.business_id == current_business.id,
        SupplierBalance.supplier_id == supplier.id,
    )
    supplier_balance = balance.balance if balance else Decimal("0.00")
    
    # Convert ObjectId to string for response
    return SupplierResponse(
        id=str(supplier.id),
        name=supplier.name,
        phone=supplier.get_phone() if hasattr(supplier, 'get_phone') else supplier.phone,
        email=supplier.get_email() if hasattr(supplier, 'get_email') else supplier.email,
        address=supplier.address,
        is_active=supplier.is_active,
        balance=supplier_balance,
    )


def _supplier_response(supplier, balance) -> SupplierResponse:
    return SupplierResponse(
        id=str(supplier.id),
        name=supplier.name,
        phone=supplier.get_phone(),
        email=supplier.get_email(),
        address=supplier.address,
        is_active=supplier.is_active,
        balance=balance,
    )


@router.patch("/{supplier_id}", response_model=SupplierResponse)
async def update_supplier(
    supplier_id: str,
    data: SupplierUpdate,
    current_business: Business = Depends(get_current_business),
):
    """Edit a supplier's details. Past purchases keep what they recorded."""
    supplier = await supplier_service.get_supplier(supplier_id, str(current_business.id))
    await update_party(supplier, data.model_dump(exclude_unset=True))
    return _supplier_response(supplier, await party_balance(supplier))


@router.delete("/{supplier_id}", status_code=204)
async def delete_supplier(
    supplier_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Archive a supplier whose balance is zero; it can be restored."""
    supplier = await supplier_service.get_supplier(supplier_id, str(current_business.id))
    await archive_party(supplier)


@router.post("/{supplier_id}/restore", response_model=SupplierResponse)
async def restore_supplier(
    supplier_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Bring an archived supplier back."""
    supplier = await supplier_service.get_supplier(supplier_id, str(current_business.id))
    await restore_party(supplier)
    return _supplier_response(supplier, await party_balance(supplier))


@router.get("/{supplier_id}/transactions", response_model=List[SupplierTransactionResponse])
async def list_supplier_transactions(
    supplier_id: str,
    start_date: Optional[datetime] = Query(None),
    end_date: Optional[datetime] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    current_business: Business = Depends(get_current_business),
):
    """List supplier ledger transactions (purchases and payments)."""
    transactions = await supplier_service.list_transactions(
        business_id=str(current_business.id),
        supplier_id=supplier_id,
        start_date=start_date,
        end_date=end_date,
        limit=limit,
        offset=offset,
    )
    return [
        SupplierTransactionResponse(
            id=str(t.id),
            supplier_id=str(t.supplier_id),
            transaction_type=t.transaction_type,
            amount=t.amount,
            date=t.date,
            reference_id=str(t.reference_id) if t.reference_id else None,
            reference_type=t.reference_type,
            remarks=t.remarks,
            created_at=getattr(t, "created_at", None),
        )
        for t in transactions
    ]


@router.post("/{supplier_id}/payments", status_code=201)
async def record_payment(
    supplier_id: str,
    data: SupplierPaymentCreate,
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
):
    """Record supplier payment."""
    transaction = await supplier_service.record_payment(
        business_id=str(current_business.id),
        supplier_id=supplier_id,
        amount=data.amount,
        date=data.date,
        remarks=data.remarks,
        user_id=str(current_user.id),
        payment_mode=data.payment_mode,
        bank_account_id=data.bank_account_id,
    )
    return transaction


@router.post("/{supplier_id}/purchases", status_code=201)
async def record_purchase(
    supplier_id: str,
    data: SupplierPurchaseCreate,
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
):
    """Record supplier purchase (with optional stock integration)."""
    transaction = await supplier_service.record_purchase(
        business_id=str(current_business.id),
        supplier_id=supplier_id,
        amount=data.amount,
        date=data.date,
        items=data.items,
        remarks=data.remarks,
        user_id=str(current_user.id),
    )
    return transaction

