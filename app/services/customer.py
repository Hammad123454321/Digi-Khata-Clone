"""Customer service."""
from datetime import datetime, timezone
from typing import Optional
from decimal import Decimal
from beanie import PydanticObjectId
from pymongo.errors import DuplicateKeyError

from app.core.exceptions import NotFoundError, BusinessLogicError, ValidationError
from app.core.validators import validate_positive_amount
from app.models.customer import Customer, CustomerTransaction, CustomerBalance
from app.models.bank import BankAccount
from app.services.money import move_money, resolve_bank_account, undo_money
from app.core.logging import get_logger
from app.core.phone import name_or_phone_filter
from app.core.transactions import transactional

logger = get_logger(__name__)


class CustomerService:
    """Customer management service."""

    @staticmethod
    @transactional
    async def create_customer(
        business_id: str,  # ObjectId string
        name: str,
        phone: Optional[str] = None,
        email: Optional[str] = None,
        address: Optional[str] = None,
    ) -> Customer:
        """Create a new customer."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        customer = Customer(
            business_id=business_obj_id,
            name=name,
            address=address,
            is_active=True,
        )
        if phone:
            customer.set_phone(phone)
        if email:
            customer.set_email(email)
        await customer.insert()

        # Create initial balance
        balance = CustomerBalance(
            business_id=business_obj_id,
            customer_id=customer.id,
            balance=Decimal("0.00"),
        )
        await balance.insert()

        logger.info("customer_created", business_id=business_id, customer_id=str(customer.id), name=name)
        return customer

    @staticmethod
    async def get_customer(customer_id: str, business_id: str) -> Customer:
        """Get customer by ID."""
        try:
            customer_obj_id = PydanticObjectId(customer_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Customer not found")

        customer = await Customer.find_one(
            Customer.id == customer_obj_id,
            Customer.business_id == business_obj_id,
        )

        if not customer:
            raise NotFoundError("Customer not found")

        return customer

    @staticmethod
    async def deactivate_customer(customer_id: str, business_id: str) -> Customer:
        """Deactivate (soft delete) a customer."""
        customer = await CustomerService.get_customer(customer_id, business_id)
        customer.is_active = False
        await customer.save()
        logger.info(
            "customer_deactivated",
            business_id=business_id,
            customer_id=customer_id,
        )
        return customer

    @staticmethod
    async def list_customers(
        business_id: str,
        is_active: Optional[bool] = None,
        search: Optional[str] = None,
        limit: int = 100,
        offset: int = 0,
    ) -> list[Customer]:
        """List customers."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        query = Customer.find(Customer.business_id == business_obj_id)

        if is_active is not None:
            query = query.find(Customer.is_active == is_active)
        if search:
            query = query.find(name_or_phone_filter(Customer, search))

        customers = await query.sort("+name").skip(offset).limit(limit).to_list()
        # Note: balances for each customer are resolved at the API layer when needed,
        # to avoid mutating Beanie/Pydantic models with undeclared fields.
        return customers

    @staticmethod
    async def record_payment(**kwargs) -> CustomerTransaction:
        """Record a customer payment and its money movement, atomically.

        A retry of a request still being saved (same client_request_id) gets
        the payment that was saved, not a second one.
        """
        try:
            return await CustomerService._record_payment(**kwargs)
        except DuplicateKeyError:
            request_id = (kwargs.get("client_request_id") or "").strip()
            if request_id:
                existing = await CustomerTransaction.find_one(
                    CustomerTransaction.business_id == PydanticObjectId(kwargs["business_id"]),
                    CustomerTransaction.customer_id == PydanticObjectId(kwargs["customer_id"]),
                    CustomerTransaction.transaction_type == "payment",
                    CustomerTransaction.client_request_id == request_id,
                )
                if existing:
                    logger.info(
                        "customer_payment_idempotent_duplicate_blocked",
                        business_id=kwargs["business_id"],
                        customer_id=kwargs["customer_id"],
                        client_request_id=request_id,
                        transaction_id=str(existing.id),
                    )
                    return existing
            raise

    @staticmethod
    @transactional
    async def _record_payment(
        business_id: str,
        customer_id: str,
        amount: Decimal,
        date: datetime,
        invoice_id: Optional[str] = None,
        client_request_id: Optional[str] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
        payment_mode: str = "cash",
        bank_account_id: Optional[str] = None,
    ) -> CustomerTransaction:
        """Record customer payment (optionally linked to invoice)."""
        # Validate amount
        validate_positive_amount(amount, "payment amount")
        
        try:
            business_obj_id = PydanticObjectId(business_id)
            customer_obj_id = PydanticObjectId(customer_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business or customer ID format",
                {
                    "business_id": [f"'{business_id}' is not a valid ObjectId"],
                    "customer_id": [f"'{customer_id}' is not a valid ObjectId"],
                },
            )

        customer = await CustomerService.get_customer(customer_id, business_id)
        normalized_request_id = (
            client_request_id.strip() if isinstance(client_request_id, str) else None
        )
        if normalized_request_id == "":
            normalized_request_id = None

        # Idempotency guard: if this payment request was already processed, return it.
        if normalized_request_id:
            existing_transaction = await CustomerTransaction.find_one(
                CustomerTransaction.business_id == business_obj_id,
                CustomerTransaction.customer_id == customer_obj_id,
                CustomerTransaction.transaction_type == "payment",
                CustomerTransaction.client_request_id == normalized_request_id,
            )
            if existing_transaction:
                logger.info(
                    "customer_payment_idempotent_replay",
                    business_id=business_id,
                    customer_id=customer_id,
                    client_request_id=normalized_request_id,
                    transaction_id=str(existing_transaction.id),
                )
                return existing_transaction

        # If invoice_id provided, validate and update invoice
        invoice = None
        new_paid_amount = None
        if invoice_id:
            from app.models.invoice import Invoice
            
            try:
                invoice_obj_id = PydanticObjectId(invoice_id)
            except (ValueError, TypeError):
                raise NotFoundError("Invalid invoice ID format")
            
            invoice = await Invoice.find_one(
                Invoice.id == invoice_obj_id,
                Invoice.business_id == business_obj_id,
                Invoice.customer_id == customer_obj_id,
            )
            
            if not invoice:
                raise NotFoundError("Invoice not found or does not belong to this customer")
            
            # Validate invoice is credit type
            if invoice.invoice_type.value != "credit":
                raise BusinessLogicError("Only credit invoices can receive payments")
            
            # Calculate new paid amount
            new_paid_amount = invoice.paid_amount + amount
            
            # Validate payment doesn't exceed total amount
            if new_paid_amount > invoice.total_amount:
                raise BusinessLogicError(
                    f"Payment amount exceeds invoice balance. "
                    f"Invoice total: {invoice.total_amount}, "
                    f"Already paid: {invoice.paid_amount}, "
                    f"Remaining: {invoice.total_amount - invoice.paid_amount}"
                )
            
        bank_account = await resolve_bank_account(business_obj_id, payment_mode, bank_account_id)

        # Create payment transaction
        user_obj_id = None
        if user_id:
            try:
                user_obj_id = PydanticObjectId(user_id)
            except (ValueError, TypeError):
                pass

        transaction = CustomerTransaction(
            business_id=business_obj_id,
            customer_id=customer_obj_id,
            payment_mode=payment_mode,
            bank_account_id=bank_account.id if bank_account else None,
            transaction_type="payment",
            amount=amount,
            date=date,
            reference_id=PydanticObjectId(invoice_id) if invoice_id else None,
            reference_type="invoice" if invoice_id else None,
            client_request_id=normalized_request_id,
            remarks=remarks,
            created_by_user_id=user_obj_id,
        )
        # A duplicate key means the same client_request_id raced in twice;
        # record_payment answers that with the payment that won.
        await transaction.insert()

        # Update invoice paid amount after transaction insert succeeds.
        if invoice and new_paid_amount is not None:
            invoice.paid_amount = new_paid_amount
            await invoice.save()

        payment_remarks = f"Payment from {customer.name}"
        if invoice:
            payment_remarks += f" (Invoice {invoice.invoice_number})"

        await move_money(
            business_id=business_id,
            account=bank_account,
            money_in=True,
            amount=amount,
            date=date,
            source="customer_payment",
            remarks=payment_remarks,
            reference_id=str(transaction.id),
            reference_type="customer_payment",
            user_id=user_id,
        )

        # Update customer balance
        await CustomerService._update_customer_balance(business_id, customer_id)

        logger.info(
            "customer_payment_recorded",
            business_id=business_id,
            customer_id=customer_id,
            invoice_id=invoice_id,
            amount=str(amount),
        )

        return transaction

    @staticmethod
    async def _get_payment_transaction(
        business_id: str,
        customer_id: str,
        transaction_id: str,
    ) -> tuple[CustomerTransaction, PydanticObjectId, PydanticObjectId]:
        """Load and validate a payment transaction for a customer."""
        try:
            business_obj_id = PydanticObjectId(business_id)
            customer_obj_id = PydanticObjectId(customer_id)
            transaction_obj_id = PydanticObjectId(transaction_id)
        except (ValueError, TypeError):
            raise NotFoundError("Transaction not found")

        transaction = await CustomerTransaction.find_one(
            CustomerTransaction.id == transaction_obj_id,
            CustomerTransaction.business_id == business_obj_id,
            CustomerTransaction.customer_id == customer_obj_id,
        )
        if not transaction:
            raise NotFoundError("Transaction not found")
        if transaction.transaction_type != "payment":
            raise BusinessLogicError("Only payment transactions can be changed")

        return transaction, business_obj_id, customer_obj_id

    @staticmethod
    @transactional
    async def update_payment_transaction(
        business_id: str,
        customer_id: str,
        transaction_id: str,
        amount: Optional[Decimal] = None,
        date: Optional[datetime] = None,
        remarks: Optional[str] = None,
    ) -> CustomerTransaction:
        """Update a customer payment transaction."""
        transaction, business_obj_id, _ = await CustomerService._get_payment_transaction(
            business_id=business_id,
            customer_id=customer_id,
            transaction_id=transaction_id,
        )

        new_amount = amount if amount is not None else transaction.amount
        validate_positive_amount(new_amount, "payment amount")
        new_date = date or transaction.date
        normalized_remarks = remarks
        if isinstance(normalized_remarks, str):
            normalized_remarks = normalized_remarks.strip()
            if normalized_remarks == "":
                normalized_remarks = None

        # If this payment is linked with an invoice, adjust invoice paid amount by delta.
        delta = new_amount - transaction.amount
        if transaction.reference_type == "invoice" and transaction.reference_id:
            from app.models.invoice import Invoice

            invoice = await Invoice.find_one(
                Invoice.id == transaction.reference_id,
                Invoice.business_id == business_obj_id,
            )
            if invoice:
                updated_paid_amount = invoice.paid_amount + delta
                if updated_paid_amount < Decimal("0.00"):
                    updated_paid_amount = Decimal("0.00")
                if updated_paid_amount > invoice.total_amount:
                    raise BusinessLogicError(
                        f"Payment amount exceeds invoice balance. "
                        f"Invoice total: {invoice.total_amount}, "
                        f"Already paid: {invoice.paid_amount}, "
                        f"Remaining: {invoice.total_amount - invoice.paid_amount}"
                    )
                invoice.paid_amount = updated_paid_amount
                await invoice.save()

        transaction.amount = new_amount
        transaction.date = new_date
        transaction.remarks = normalized_remarks
        await transaction.save()

        # Re-record the cash or bank leg with the new amount and date; undoing
        # it first puts the drawer or account balance back.
        bank_account = None
        if transaction.bank_account_id:
            bank_account = await BankAccount.get(transaction.bank_account_id)
        await undo_money(
            business_id=business_id,
            reference_id=transaction.id,
            reference_type="customer_payment",
        )
        await move_money(
            business_id=business_id,
            account=bank_account,
            money_in=True,
            amount=new_amount,
            date=new_date,
            source="customer_payment",
            remarks=normalized_remarks or "Customer payment",
            reference_id=str(transaction.id),
            reference_type="customer_payment",
            user_id=str(transaction.created_by_user_id) if transaction.created_by_user_id else None,
        )

        await CustomerService._update_customer_balance(business_id, customer_id)

        logger.info(
            "customer_payment_updated",
            business_id=business_id,
            customer_id=customer_id,
            transaction_id=transaction_id,
            amount=str(new_amount),
        )

        return transaction

    @staticmethod
    @transactional
    async def delete_payment_transaction(
        business_id: str,
        customer_id: str,
        transaction_id: str,
    ) -> None:
        """Delete a customer payment transaction and reverse side-effects."""
        transaction, business_obj_id, _ = await CustomerService._get_payment_transaction(
            business_id=business_id,
            customer_id=customer_id,
            transaction_id=transaction_id,
        )

        if transaction.reference_type == "invoice" and transaction.reference_id:
            from app.models.invoice import Invoice

            invoice = await Invoice.find_one(
                Invoice.id == transaction.reference_id,
                Invoice.business_id == business_obj_id,
            )
            if invoice:
                invoice.paid_amount = max(
                    Decimal("0.00"),
                    invoice.paid_amount - transaction.amount,
                )
                await invoice.save()

        await undo_money(
            business_id=business_id,
            reference_id=transaction.id,
            reference_type="customer_payment",
        )

        await transaction.delete()
        await CustomerService._update_customer_balance(business_id, customer_id)

        logger.info(
            "customer_payment_deleted",
            business_id=business_id,
            customer_id=customer_id,
            transaction_id=transaction_id,
        )

    @staticmethod
    async def _update_customer_balance(business_id: str, customer_id: str) -> None:
        """Update customer balance."""
        try:
            business_obj_id = PydanticObjectId(business_id)
            customer_obj_id = PydanticObjectId(customer_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business or customer ID format",
                {
                    "business_id": [f"'{business_id}' is not a valid ObjectId"],
                    "customer_id": [f"'{customer_id}' is not a valid ObjectId"],
                },
            )

        # Calculate balance from transactions
        credit_transactions = await CustomerTransaction.find(
            CustomerTransaction.business_id == business_obj_id,
            CustomerTransaction.customer_id == customer_obj_id,
            CustomerTransaction.transaction_type == "credit",
        ).to_list()
        total_credit = sum(t.amount for t in credit_transactions) or Decimal("0.00")

        payment_transactions = await CustomerTransaction.find(
            CustomerTransaction.business_id == business_obj_id,
            CustomerTransaction.customer_id == customer_obj_id,
            CustomerTransaction.transaction_type == "payment",
        ).to_list()
        total_payment = sum(t.amount for t in payment_transactions) or Decimal("0.00")

        balance = total_credit - total_payment

        # Get last transaction date
        all_transactions = await CustomerTransaction.find(
            CustomerTransaction.business_id == business_obj_id,
            CustomerTransaction.customer_id == customer_obj_id,
        ).sort("-date").limit(1).to_list()
        
        last_transaction_date = all_transactions[0].date if all_transactions else datetime.now(timezone.utc)

        # Update or create balance
        customer_balance = await CustomerBalance.find_one(
            CustomerBalance.business_id == business_obj_id,
            CustomerBalance.customer_id == customer_obj_id,
        )

        if customer_balance:
            customer_balance.balance = balance
            customer_balance.last_transaction_date = last_transaction_date
            await customer_balance.save()
        else:
            customer_balance = CustomerBalance(
                business_id=business_obj_id,
                customer_id=customer_obj_id,
                balance=balance,
                last_transaction_date=last_transaction_date,
            )
            await customer_balance.insert()

        await CustomerService._allocate_payments(
            business_obj_id, customer_obj_id, payment_transactions
        )

    @staticmethod
    async def _allocate_payments(
        business_obj_id: PydanticObjectId,
        customer_obj_id: PydanticObjectId,
        payments: list[CustomerTransaction],
    ) -> None:
        """Set each credit invoice's paid amount from the customer's payments.

        A payment made against an invoice counts for that invoice. A general
        payment settles the oldest unpaid invoices first; whatever is left
        stays on the customer as an advance and settles the next invoices.
        Recomputed from scratch on every change, so editing or deleting any
        payment or invoice leaves the allocation consistent.
        """
        from app.models.invoice import Invoice, InvoiceType

        invoices = await Invoice.find(
            Invoice.business_id == business_obj_id,
            Invoice.customer_id == customer_obj_id,
            Invoice.invoice_type == InvoiceType.CREDIT,
        ).to_list()
        invoices.sort(key=lambda inv: (inv.date, inv.created_at, str(inv.id)))

        paid = {inv.id: Decimal("0.00") for inv in invoices}
        general = []
        for payment in payments:
            if payment.reference_type == "invoice" and payment.reference_id in paid:
                paid[payment.reference_id] += payment.amount
            else:
                general.append(payment)

        pool = sum((p.amount for p in general), Decimal("0.00"))
        for inv in invoices:
            if pool <= 0:
                break
            outstanding = inv.total_amount - paid[inv.id]
            if outstanding > 0:
                applied = min(outstanding, pool)
                paid[inv.id] += applied
                pool -= applied

        for inv in invoices:
            new_paid = min(paid[inv.id], inv.total_amount)
            if inv.paid_amount != new_paid:
                inv.paid_amount = new_paid
                await inv.save()

    @staticmethod
    async def list_transactions(
        business_id: str,
        customer_id: str,
        start_date: Optional[datetime] = None,
        end_date: Optional[datetime] = None,
        limit: int = 100,
        offset: int = 0,
    ) -> list[CustomerTransaction]:
        """List customer transactions."""
        try:
            business_obj_id = PydanticObjectId(business_id)
            customer_obj_id = PydanticObjectId(customer_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business or customer ID format",
                {
                    "business_id": [f"'{business_id}' is not a valid ObjectId"],
                    "customer_id": [f"'{customer_id}' is not a valid ObjectId"],
                },
            )

        query = CustomerTransaction.find(
            CustomerTransaction.business_id == business_obj_id,
            CustomerTransaction.customer_id == customer_obj_id,
        )

        if start_date:
            query = query.find(CustomerTransaction.date >= start_date)
        if end_date:
            query = query.find(CustomerTransaction.date <= end_date)

        transactions = await query.sort("-date").skip(offset).limit(limit).to_list()
        return transactions


# Singleton instance
customer_service = CustomerService()
