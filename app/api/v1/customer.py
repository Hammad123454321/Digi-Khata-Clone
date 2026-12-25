"""Customer endpoints."""
from typing import List, Optional
from datetime import datetime
from decimal import Decimal
from fastapi import APIRouter, Depends, Query
from beanie.operators import In

from app.api.dependencies import get_current_user, get_current_business
from app.models.user import User
from app.models.business import Business
from app.models.customer import CustomerBalance
from app.models.invoice import Invoice, InvoiceItem, InvoiceType
from app.schemas.customer import (
    CustomerCreate,
    CustomerUpdate,
    CustomerResponse,
    CustomerPaymentCreate,
    CustomerPaymentUpdate,
    CustomerTransactionResponse,
)
from app.services.customer import customer_service
from app.services.parties import archive_party, party_balance, restore_party, update_party

router = APIRouter(prefix="/customers", tags=["Customers"])


@router.post("", response_model=CustomerResponse, status_code=201)
async def create_customer(
    data: CustomerCreate,
    current_business: Business = Depends(get_current_business),
):
    """Create a new customer."""
    customer = await customer_service.create_customer(
        business_id=str(current_business.id),
        name=data.name,
        phone=data.phone,
        email=data.email,
        address=data.address,
    )
    # Convert ObjectId to string for response
    return CustomerResponse(
        id=str(customer.id),
        name=customer.name,
        phone=customer.get_phone() if hasattr(customer, 'get_phone') else customer.phone,
        email=customer.get_email() if hasattr(customer, 'get_email') else customer.email,
        address=customer.address,
        is_active=customer.is_active,
        balance=None,
    )


@router.get("", response_model=List[CustomerResponse])
async def list_customers(
    is_active: Optional[bool] = Query(None),
    search: Optional[str] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    current_business: Business = Depends(get_current_business),
):
    """List customers."""
    customers = await customer_service.list_customers(
        business_id=str(current_business.id),
        is_active=is_active,
        search=search,
        limit=limit,
        offset=offset,
    )

    # Batch-fetch balances for all listed customers so the list response
    # carries the real balance (the detail endpoint resolves it per-customer).
    customer_ids = [c.id for c in customers]
    balance_by_customer: dict = {}
    if customer_ids:
        balances = await CustomerBalance.find(
            CustomerBalance.business_id == current_business.id,
            In(CustomerBalance.customer_id, customer_ids),
        ).to_list()
        balance_by_customer = {b.customer_id: b.balance for b in balances}

    # Convert ObjectIds to strings for response
    return [
        CustomerResponse(
            id=str(c.id),
            name=c.name,
            phone=c.get_phone() if hasattr(c, 'get_phone') else c.phone,
            email=c.get_email() if hasattr(c, 'get_email') else c.email,
            address=c.address,
            is_active=c.is_active,
            balance=balance_by_customer.get(c.id, Decimal("0.00")),
        )
        for c in customers
    ]


@router.get("/{customer_id}", response_model=CustomerResponse)
async def get_customer(
    customer_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Get customer details."""
    customer = await customer_service.get_customer(customer_id, str(current_business.id))
    
    # Add balance
    balance = await CustomerBalance.find_one(
        CustomerBalance.business_id == current_business.id,
        CustomerBalance.customer_id == customer.id,
    )
    customer_balance = balance.balance if balance else Decimal("0.00")
    
    # Convert ObjectId to string for response
    return CustomerResponse(
        id=str(customer.id),
        name=customer.name,
        phone=customer.get_phone() if hasattr(customer, 'get_phone') else customer.phone,
        email=customer.get_email() if hasattr(customer, 'get_email') else customer.email,
        address=customer.address,
        is_active=customer.is_active,
        balance=customer_balance,
    )


def _customer_response(customer, balance) -> CustomerResponse:
    return CustomerResponse(
        id=str(customer.id),
        name=customer.name,
        phone=customer.get_phone(),
        email=customer.get_email(),
        address=customer.address,
        is_active=customer.is_active,
        balance=balance,
    )


@router.patch("/{customer_id}", response_model=CustomerResponse)
async def update_customer(
    customer_id: str,
    data: CustomerUpdate,
    current_business: Business = Depends(get_current_business),
):
    """Edit a customer's details. Past invoices keep what they recorded."""
    customer = await customer_service.get_customer(customer_id, str(current_business.id))
    await update_party(customer, data.model_dump(exclude_unset=True))
    return _customer_response(customer, await party_balance(customer))


@router.delete("/{customer_id}", status_code=204)
async def delete_customer(
    customer_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Archive a customer whose balance is zero; it can be restored."""
    customer = await customer_service.get_customer(customer_id, str(current_business.id))
    await archive_party(customer)


@router.post("/{customer_id}/restore", response_model=CustomerResponse)
async def restore_customer(
    customer_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Bring an archived customer back."""
    customer = await customer_service.get_customer(customer_id, str(current_business.id))
    await restore_party(customer)
    return _customer_response(customer, await party_balance(customer))


@router.post("/{customer_id}/payments", response_model=CustomerTransactionResponse, status_code=201)
async def record_payment(
    customer_id: str,
    data: CustomerPaymentCreate,
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
):
    """Record customer payment (optionally linked to invoice)."""
    transaction = await customer_service.record_payment(
        business_id=str(current_business.id),
        customer_id=customer_id,
        amount=data.amount,
        date=data.date,
        invoice_id=str(data.invoice_id) if data.invoice_id else None,
        client_request_id=data.client_request_id,
        remarks=data.remarks,
        user_id=str(current_user.id),
        payment_mode=data.payment_mode,
        bank_account_id=data.bank_account_id,
    )
    # Convert ObjectIds to strings for response
    return CustomerTransactionResponse(
        id=str(transaction.id),
        transaction_type=transaction.transaction_type,
        amount=transaction.amount,
        date=transaction.date,
        reference_id=str(transaction.reference_id) if transaction.reference_id else None,
        reference_type=transaction.reference_type,
        client_request_id=transaction.client_request_id,
        payment_mode=transaction.payment_mode,
        bank_account_id=str(transaction.bank_account_id) if transaction.bank_account_id else None,
        remarks=transaction.remarks,
        created_at=transaction.created_at,
    )


@router.get("/{customer_id}/transactions", response_model=List[CustomerTransactionResponse])
async def list_customer_transactions(
    customer_id: str,
    start_date: Optional[datetime] = Query(None),
    end_date: Optional[datetime] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    current_business: Business = Depends(get_current_business),
):
    """List customer transactions."""
    transactions = await customer_service.list_transactions(
        business_id=str(current_business.id),
        customer_id=customer_id,
        start_date=start_date,
        end_date=end_date,
        limit=limit,
        offset=offset,
    )

    invoice_ids = [
        t.reference_id
        for t in transactions
        if t.reference_type == "invoice" and t.reference_id is not None
    ]
    invoice_map = {}
    invoice_item_counts: dict[str, int] = {}
    if invoice_ids:
        invoices = await Invoice.find(
            Invoice.business_id == current_business.id,
            In(Invoice.id, invoice_ids),
        ).to_list()
        invoice_map = {str(invoice.id): invoice for invoice in invoices}

        invoice_items = await InvoiceItem.find(
            In(InvoiceItem.invoice_id, invoice_ids),
        ).to_list()
        for item in invoice_items:
            key = str(item.invoice_id)
            invoice_item_counts[key] = invoice_item_counts.get(key, 0) + 1

    def _invoice_status(invoice: Invoice) -> str:
        if invoice.invoice_type == InvoiceType.CASH:
            return "paid"
        if invoice.paid_amount >= invoice.total_amount:
            return "paid"
        if invoice.paid_amount > 0:
            return "partially_paid"
        return "unpaid"

    # Convert ObjectIds to strings for response
    return [
        CustomerTransactionResponse(
            id=str(t.id),
            transaction_type=t.transaction_type,
            amount=t.amount,
            date=t.date,
            reference_id=str(t.reference_id) if t.reference_id else None,
            reference_type=t.reference_type,
            client_request_id=t.client_request_id,
            payment_mode=t.payment_mode,
            bank_account_id=str(t.bank_account_id) if t.bank_account_id else None,
            invoice_number=(
                invoice_map[str(t.reference_id)].invoice_number
                if t.reference_id and str(t.reference_id) in invoice_map
                else None
            ),
            invoice_date=(
                invoice_map[str(t.reference_id)].date
                if t.reference_id and str(t.reference_id) in invoice_map
                else None
            ),
            invoice_total=(
                invoice_map[str(t.reference_id)].total_amount
                if t.reference_id and str(t.reference_id) in invoice_map
                else None
            ),
            invoice_status=(
                _invoice_status(invoice_map[str(t.reference_id)])
                if t.reference_id and str(t.reference_id) in invoice_map
                else None
            ),
            invoice_item_count=(
                invoice_item_counts.get(str(t.reference_id), 0)
                if t.reference_id and str(t.reference_id) in invoice_map
                else None
            ),
            remarks=t.remarks,
            created_at=t.created_at,
        )
        for t in transactions
    ]


@router.put(
    "/{customer_id}/payments/{transaction_id}",
    response_model=CustomerTransactionResponse,
)
@router.patch(
    "/{customer_id}/payments/{transaction_id}",
    response_model=CustomerTransactionResponse,
)
async def update_payment(
    customer_id: str,
    transaction_id: str,
    data: CustomerPaymentUpdate,
    current_business: Business = Depends(get_current_business),
):
    """Update customer payment transaction."""
    transaction = await customer_service.update_payment_transaction(
        business_id=str(current_business.id),
        customer_id=customer_id,
        transaction_id=transaction_id,
        amount=data.amount,
        date=data.date,
        remarks=data.remarks,
    )
    return CustomerTransactionResponse(
        id=str(transaction.id),
        transaction_type=transaction.transaction_type,
        amount=transaction.amount,
        date=transaction.date,
        reference_id=str(transaction.reference_id) if transaction.reference_id else None,
        reference_type=transaction.reference_type,
        client_request_id=transaction.client_request_id,
        payment_mode=transaction.payment_mode,
        bank_account_id=str(transaction.bank_account_id) if transaction.bank_account_id else None,
        remarks=transaction.remarks,
        created_at=transaction.created_at,
    )


@router.delete("/{customer_id}/payments/{transaction_id}", status_code=204)
async def delete_payment(
    customer_id: str,
    transaction_id: str,
    current_business: Business = Depends(get_current_business),
):
    """Delete customer payment transaction."""
    await customer_service.delete_payment_transaction(
        business_id=str(current_business.id),
        customer_id=customer_id,
        transaction_id=transaction_id,
    )
