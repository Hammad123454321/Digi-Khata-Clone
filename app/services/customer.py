"""Customer service."""
from datetime import datetime, timezone
from typing import Optional
from decimal import Decimal
from beanie import PydanticObjectId
from pymongo.errors import DuplicateKeyError

from app.core.exceptions import NotFoundError, BusinessLogicError, ValidationError
from app.core.validators import validate_positive_amount
from app.models.customer import Customer, CustomerTransaction, CustomerBalance
from app.models.cash import CashTransaction, CashTransactionType
from app.core.logging import get_logger

logger = get_logger(__name__)


class CustomerService:
    """Customer management service."""

    @staticmethod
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
            # MongoDB regex for case-insensitive search
            import re
            search_regex = re.compile(re.escape(search), re.IGNORECASE)
            # Name only: phone is stored encrypted, so a regex over it would
            # match ciphertext (false positives) rather than the number.
            query = query.find(Customer.name == search_regex)

        customers = await query.sort("+name").skip(offset).limit(limit).to_list()
        # Note: balances for each customer are resolved at the API layer when needed,
        # to avoid mutating Beanie/Pydantic models with undeclared fields.
        return customers

    @staticmethod
    async def record_payment(
        business_id: str,
        customer_id: str,
        amount: Decimal,
        date: datetime,
        invoice_id: Optional[str] = None,
        client_request_id: Optional[str] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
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
            transaction_type="payment",
            amount=amount,
            date=date,
            reference_id=PydanticObjectId(invoice_id) if invoice_id else None,
            reference_type="invoice" if invoice_id else None,
            client_request_id=normalized_request_id,
            remarks=remarks,
            created_by_user_id=user_obj_id,
        )
        try:
            await transaction.insert()
        except DuplicateKeyError:
            if normalized_request_id:
                existing_transaction = await CustomerTransaction.find_one(
                    CustomerTransaction.business_id == business_obj_id,
                    CustomerTransaction.customer_id == customer_obj_id,
                    CustomerTransaction.transaction_type == "payment",
                    CustomerTransaction.client_request_id == normalized_request_id,
                )
                if existing_transaction:
                    logger.info(
                        "customer_payment_idempotent_duplicate_blocked",
                        business_id=business_id,
                        customer_id=customer_id,
                        client_request_id=normalized_request_id,
                        transaction_id=str(existing_transaction.id),
                    )
                    return existing_transaction
            raise

        # Update invoice paid amount after transaction insert succeeds.
        if invoice and new_paid_amount is not None:
            invoice.paid_amount = new_paid_amount
            await invoice.save()

        # Create cash transaction
        from app.services.cash import cash_service
        payment_remarks = f"Payment from {customer.name}"
        if invoice:
            payment_remarks += f" (Invoice {invoice.invoice_number})"
        
        await cash_service.create_transaction(
            business_id=business_id,
            transaction_type="cash_in",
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

        # Keep linked cash transaction in sync, and recompute the daily balance
        # for both the old and the new date so an edited amount/date propagates
        # through the cash chain (previously the leg was mutated but the snapshot
        # was never re-derived).
        cash_transactions = await CashTransaction.find(
            CashTransaction.business_id == business_obj_id,
            CashTransaction.reference_type == "customer_payment",
            CashTransaction.reference_id == transaction.id,
        ).to_list()
        affected_cash_dates = {cash_txn.date.date() for cash_txn in cash_transactions}
        for cash_txn in cash_transactions:
            cash_txn.amount = new_amount
            cash_txn.date = new_date
            cash_txn.remarks = (
                normalized_remarks
                if normalized_remarks is not None
                else cash_txn.remarks
            )
            await cash_txn.save()

        if cash_transactions:
            from app.services.cash import cash_service

            affected_cash_dates.add(new_date.date())
            for affected_date in sorted(affected_cash_dates):
                await cash_service._update_daily_balance(business_id, affected_date)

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

        # Capture cash-leg dates before deletion so we can recompute the daily
        # balance snapshot (otherwise the cached balance overstates cash-in).
        cash_legs = await CashTransaction.find(
            CashTransaction.business_id == business_obj_id,
            CashTransaction.reference_type == "customer_payment",
            CashTransaction.reference_id == transaction.id,
        ).to_list()
        affected_cash_dates = {leg.date.date() for leg in cash_legs}

        await CashTransaction.find(
            CashTransaction.business_id == business_obj_id,
            CashTransaction.reference_type == "customer_payment",
            CashTransaction.reference_id == transaction.id,
        ).delete()

        if affected_cash_dates:
            from app.services.cash import cash_service

            for affected_date in affected_cash_dates:
                await cash_service._update_daily_balance(business_id, affected_date)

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
