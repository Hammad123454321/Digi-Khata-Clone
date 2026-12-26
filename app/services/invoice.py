"""Invoice service."""
from datetime import datetime
from typing import Optional, List, Dict
from decimal import Decimal
from beanie import PydanticObjectId
from beanie.operators import In
from pymongo.errors import DuplicateKeyError

from app.core.exceptions import NotFoundError, BusinessLogicError, ValidationError
from app.models.invoice import Invoice, InvoiceItem, InvoiceType
from app.models.item import Item
from app.models.customer import Customer, CustomerTransaction
from app.models.cash import CashTransaction
from app.models.item import InventoryTransaction, InventoryTransactionType
from app.core.counters import next_sequence
from app.core.transactions import current_session, transactional
from app.core.logging import get_logger

logger = get_logger(__name__)


class InvoiceService:
    """Invoice management service."""

    @staticmethod
    async def generate_invoice_number(business_id: str) -> str:
        """Next invoice number for the business: INV-000001, INV-000002, ...

        Taken from an atomic per-business counter, so two devices saving at the
        same moment never get the same number. A business that already has
        invoices continues after its highest existing sequence.
        """
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        async def highest_existing() -> int:
            highest = 0
            async for doc in Invoice.get_motor_collection().find(
                {"business_id": business_obj_id}, {"invoice_number": 1}, session=current_session()
            ):
                suffix = str(doc.get("invoice_number") or "").rsplit("-", 1)[-1]
                if suffix.isdigit():
                    highest = max(highest, int(suffix))
            return highest

        seq = await next_sequence(
            Invoice.get_motor_collection().database, f"invoice:{business_id}", highest_existing
        )
        return f"INV-{seq:06d}"

    @staticmethod
    async def create_invoice(**kwargs) -> Invoice:
        """Create an invoice with its lines, stock movements and money, atomically.

        A retry of a request that is still being saved (same client_request_id)
        gets the invoice that was saved, not a second one.
        """
        try:
            return await InvoiceService._create_invoice(**kwargs)
        except DuplicateKeyError:
            request_id = (kwargs.get("client_request_id") or "").strip()
            if request_id:
                existing = await Invoice.find_one(
                    Invoice.business_id == PydanticObjectId(kwargs["business_id"]),
                    Invoice.client_request_id == request_id,
                )
                if existing:
                    logger.info(
                        "invoice_idempotent_duplicate_blocked",
                        business_id=kwargs["business_id"],
                        client_request_id=request_id,
                        invoice_id=str(existing.id),
                    )
                    return existing
            raise

    @staticmethod
    @transactional
    async def _create_invoice(
        business_id: str,
        customer_id: Optional[str],
        invoice_type: str,
        date: datetime,
        items: List[dict],
        tax_amount: Decimal = Decimal("0.00"),
        discount_amount: Decimal = Decimal("0.00"),
        remarks: Optional[str] = None,
        client_request_id: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> Invoice:
        """Create a new invoice."""
        # A cash sale may be to a walk-in customer; credit needs someone to owe it.
        if not customer_id and invoice_type == "credit":
            raise BusinessLogicError("Customer is required for credit invoices")
        
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        # Validate customer exists and belongs to business
        customer_obj_id = None
        if customer_id:
            try:
                customer_obj_id = PydanticObjectId(customer_id)
            except (ValueError, TypeError):
                raise NotFoundError("Invalid customer ID format")
            customer = await Customer.find_one(
                Customer.id == customer_obj_id,
                Customer.business_id == business_obj_id,
            )
            if not customer:
                raise NotFoundError("Customer not found")

        normalized_request_id = (
            client_request_id.strip()
            if isinstance(client_request_id, str)
            else None
        )
        if normalized_request_id == "":
            normalized_request_id = None

        # Idempotency guard: if this invoice request was already processed, return it.
        if normalized_request_id:
            existing_invoice = await Invoice.find_one(
                Invoice.business_id == business_obj_id,
                Invoice.client_request_id == normalized_request_id,
            )
            if existing_invoice:
                logger.info(
                    "invoice_idempotent_replay",
                    business_id=business_id,
                    client_request_id=normalized_request_id,
                    invoice_id=str(existing_invoice.id),
                    invoice_number=existing_invoice.invoice_number,
                )
                return existing_invoice

        # Validate stock availability BEFORE creating invoice. The same item may
        # appear on several lines, so compare the summed quantity per item;
        # checking line by line let the invoice insert and then fail midway.
        from app.services.stock import stock_service
        required_by_item: Dict[str, Decimal] = {}
        for item_data in items:
            if item_data.get("item_id"):
                key = str(item_data["item_id"])
                required_by_item[key] = required_by_item.get(key, Decimal("0")) + item_data["quantity"]
        for item_id, quantity in required_by_item.items():
            try:
                item = await stock_service.get_item(item_id, business_id)
            except NotFoundError:
                raise NotFoundError(f"Item with id {item_id} not found")
            if item.current_stock < quantity:
                raise BusinessLogicError(
                    f"Insufficient stock for item '{item.name}'. "
                    f"Available: {item.current_stock}, Required: {quantity}"
                )

        # Calculate subtotal
        subtotal = sum(item["quantity"] * item["unit_price"] for item in items)
        total_amount = subtotal + tax_amount - discount_amount
        InvoiceService._validate_total(total_amount)

        user_obj_id = None
        if user_id:
            try:
                user_obj_id = PydanticObjectId(user_id)
            except (ValueError, TypeError):
                pass

        # Create invoice
        # Normalize remarks: convert empty string to None, strip whitespace
        normalized_remarks = None
        if remarks:
            normalized_remarks = remarks.strip() if isinstance(remarks, str) else str(remarks).strip()
            if not normalized_remarks:
                normalized_remarks = None
        
        # The per-business counter never repeats a number, so a duplicate key
        # here means the same client_request_id raced in twice; create_invoice
        # answers that with the invoice that won.
        invoice = Invoice(
            business_id=business_obj_id,
            customer_id=customer_obj_id,
            invoice_number=await InvoiceService.generate_invoice_number(business_id),
            invoice_type=InvoiceType(invoice_type),
            date=date,
            subtotal=subtotal,
            tax_amount=tax_amount,
            discount_amount=discount_amount,
            total_amount=total_amount,
            paid_amount=Decimal("0.00") if invoice_type == "credit" else total_amount,
            remarks=normalized_remarks,
            client_request_id=normalized_request_id,
            created_by_user_id=user_obj_id,
        )
        await invoice.insert()

        unit_costs = await InvoiceService._current_unit_costs(business_obj_id, items)

        # Create invoice items and update stock
        for item_data in items:
            item_obj_id = None
            if item_data.get("item_id"):
                try:
                    item_obj_id = PydanticObjectId(str(item_data["item_id"]))
                except (ValueError, TypeError):
                    pass

            invoice_item = InvoiceItem(
                invoice_id=invoice.id,
                item_id=item_obj_id,
                item_name=item_data["item_name"],
                quantity=item_data["quantity"],
                unit_price=item_data["unit_price"],
                total_price=item_data["quantity"] * item_data["unit_price"],
                unit_cost=unit_costs.get(item_obj_id),
            )
            await invoice_item.insert()

            # Update stock if item_id provided
            if item_data.get("item_id"):
                from app.services.stock import stock_service
                await stock_service.create_inventory_transaction(
                    business_id=business_id,
                    item_id=str(item_data["item_id"]),
                    transaction_type="stock_out",
                    quantity=item_data["quantity"],
                    date=date,
                    reference_id=str(invoice.id),
                    reference_type="invoice",
                    user_id=user_id,
                )

        # Handle cash/credit transactions
        if invoice_type == "cash":
            # Create cash transaction
            from app.services.cash import cash_service
            await cash_service.create_transaction(
                business_id=business_id,
                transaction_type="cash_in",
                amount=total_amount,
                date=date,
                source="sales",
                remarks=f"Invoice {invoice.invoice_number}",
                reference_id=str(invoice.id),
                reference_type="invoice",
                user_id=user_id,
            )
        elif invoice_type == "credit" and customer_id:
            # Create customer credit transaction
            customer_transaction = CustomerTransaction(
                business_id=business_obj_id,
                customer_id=customer_obj_id,
                transaction_type="credit",
                amount=total_amount,
                date=date,
                reference_id=invoice.id,
                reference_type="invoice",
                remarks=f"Invoice {invoice.invoice_number}",
                created_by_user_id=user_obj_id,
            )
            await customer_transaction.insert()

            # Update customer balance
            from app.services.customer import customer_service
            await customer_service._update_customer_balance(business_id, customer_id)

        logger.info("invoice_created", business_id=business_id, invoice_id=str(invoice.id), invoice_number=invoice.invoice_number)

        return invoice

    @staticmethod
    async def _current_unit_costs(
        business_obj_id: PydanticObjectId,
        items: List[Dict],
    ) -> Dict[PydanticObjectId, Decimal]:
        """Purchase price of each stock item on the invoice, as it is now."""
        item_ids = {
            PydanticObjectId(str(item_data["item_id"]))
            for item_data in items
            if item_data.get("item_id")
        }
        if not item_ids:
            return {}
        stock_items = await Item.find(
            Item.business_id == business_obj_id,
            In(Item.id, list(item_ids)),
        ).to_list()
        return {item.id: item.purchase_price for item in stock_items}

    @staticmethod
    def _validate_total(total_amount: Decimal) -> None:
        """Reject invoices whose discount exceeds subtotal plus tax."""
        if total_amount < Decimal("0"):
            raise BusinessLogicError("Discount cannot be greater than subtotal plus tax")

    @staticmethod
    async def _validate_stock_for_invoice_update(
        business_obj_id: PydanticObjectId,
        existing_items: List[InvoiceItem],
        next_items: List[dict],
    ) -> None:
        """Validate only the extra required stock compared with existing invoice items."""
        existing_qty_by_item: Dict[str, Decimal] = {}
        for item in existing_items:
            if not item.item_id:
                continue
            key = str(item.item_id)
            existing_qty_by_item[key] = existing_qty_by_item.get(key, Decimal("0")) + item.quantity

        next_qty_by_item: Dict[str, Decimal] = {}
        for item in next_items:
            item_id = item.get("item_id")
            if not item_id:
                continue
            key = str(item_id)
            quantity = item.get("quantity", Decimal("0"))
            next_qty_by_item[key] = next_qty_by_item.get(key, Decimal("0")) + quantity

        for item_id, next_qty in next_qty_by_item.items():
            current_qty = existing_qty_by_item.get(item_id, Decimal("0"))
            required_extra = next_qty - current_qty
            if required_extra <= 0:
                continue

            item_obj_id = PydanticObjectId(item_id)
            item = await Item.find_one(
                Item.id == item_obj_id,
                Item.business_id == business_obj_id,
            )
            if not item:
                raise NotFoundError(f"Item with id {item_id} not found")
            if item.current_stock < required_extra:
                raise BusinessLogicError(
                    f"Insufficient stock for item '{item.name}'. "
                    f"Available: {item.current_stock}, Required: {required_extra}"
                )

    @staticmethod
    async def _reverse_invoice_inventory_effects(
        business_obj_id: PydanticObjectId,
        invoice_obj_id: PydanticObjectId,
    ) -> None:
        """Reverse stock effects for inventory transactions linked with an invoice."""
        inventory_rows = await InventoryTransaction.find(
            InventoryTransaction.business_id == business_obj_id,
            InventoryTransaction.reference_type == "invoice",
            InventoryTransaction.reference_id == invoice_obj_id,
        ).to_list()

        for movement in inventory_rows:
            item = await Item.find_one(
                Item.id == movement.item_id,
                Item.business_id == business_obj_id,
            )
            if not item:
                continue

            if movement.transaction_type == InventoryTransactionType.STOCK_OUT:
                item.current_stock += movement.quantity
            elif movement.transaction_type == InventoryTransactionType.STOCK_IN:
                item.current_stock -= movement.quantity

            if item.current_stock < Decimal("0"):
                item.current_stock = Decimal("0")
            await item.save()
            from app.services.stock import stock_service

            await stock_service.refresh_low_stock_alert(item)

        if inventory_rows:
            await InventoryTransaction.find(
                InventoryTransaction.business_id == business_obj_id,
                InventoryTransaction.reference_type == "invoice",
                InventoryTransaction.reference_id == invoice_obj_id,
            ).delete()

    @staticmethod
    @transactional
    async def update_invoice(
        invoice_id: str,
        business_id: str,
        date: Optional[datetime] = None,
        items: Optional[List[dict]] = None,
        tax_amount: Optional[Decimal] = None,
        discount_amount: Optional[Decimal] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> Invoice:
        """Update invoice with side-effect reconciliation."""
        invoice = await InvoiceService.get_invoice(invoice_id, business_id)

        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        current_items = await InvoiceItem.find(
            InvoiceItem.invoice_id == invoice.id,
        ).to_list()

        next_date = date or invoice.date
        next_tax = tax_amount if tax_amount is not None else invoice.tax_amount
        next_discount = (
            discount_amount if discount_amount is not None else invoice.discount_amount
        )

        normalized_remarks = remarks
        if isinstance(normalized_remarks, str):
            normalized_remarks = normalized_remarks.strip()
            if normalized_remarks == "":
                normalized_remarks = None
        if remarks is None:
            normalized_remarks = invoice.remarks

        next_items = items
        if next_items is None:
            next_items = [
                {
                    "item_id": str(item.item_id) if item.item_id else None,
                    "item_name": item.item_name,
                    "quantity": item.quantity,
                    "unit_price": item.unit_price,
                }
                for item in current_items
            ]

        if not next_items:
            raise BusinessLogicError("Invoice must contain at least one item")

        await InvoiceService._validate_stock_for_invoice_update(
            business_obj_id=business_obj_id,
            existing_items=current_items,
            next_items=next_items,
        )

        next_subtotal = sum(
            item["quantity"] * item["unit_price"] for item in next_items
        )
        next_total = next_subtotal + next_tax - next_discount
        InvoiceService._validate_total(next_total)

        if invoice.invoice_type == InvoiceType.CREDIT:
            # Only payments made against this invoice bind it; general payments
            # are re-spread over the customer's invoices after the update.
            pinned = await CustomerTransaction.find(
                CustomerTransaction.business_id == business_obj_id,
                CustomerTransaction.reference_type == "invoice",
                CustomerTransaction.reference_id == invoice.id,
                CustomerTransaction.transaction_type == "payment",
            ).to_list()
            if sum((p.amount for p in pinned), Decimal("0.00")) > next_total:
                raise BusinessLogicError(
                    "Updated total cannot be lower than already received payment"
                )

        invoice.date = next_date
        invoice.subtotal = next_subtotal
        invoice.tax_amount = next_tax
        invoice.discount_amount = next_discount
        invoice.total_amount = next_total
        invoice.remarks = normalized_remarks
        if invoice.invoice_type == InvoiceType.CASH:
            invoice.paid_amount = next_total
        await invoice.save()

        await InvoiceService._reverse_invoice_inventory_effects(
            business_obj_id=business_obj_id,
            invoice_obj_id=invoice.id,
        )
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()

        # Lines already on the invoice keep the cost they were sold at; only
        # newly added stock items take today's purchase price.
        unit_costs = await InvoiceService._current_unit_costs(business_obj_id, next_items)
        unit_costs.update(
            {
                row.item_id: row.unit_cost
                for row in current_items
                if row.item_id is not None and row.unit_cost is not None
            }
        )

        for item_data in next_items:
            item_obj_id = None
            if item_data.get("item_id"):
                item_obj_id = PydanticObjectId(str(item_data["item_id"]))

            invoice_item = InvoiceItem(
                invoice_id=invoice.id,
                item_id=item_obj_id,
                item_name=item_data["item_name"],
                quantity=item_data["quantity"],
                unit_price=item_data["unit_price"],
                total_price=item_data["quantity"] * item_data["unit_price"],
                unit_cost=unit_costs.get(item_obj_id),
            )
            await invoice_item.insert()

            if item_data.get("item_id"):
                from app.services.stock import stock_service

                await stock_service.create_inventory_transaction(
                    business_id=business_id,
                    item_id=str(item_data["item_id"]),
                    transaction_type="stock_out",
                    quantity=item_data["quantity"],
                    date=next_date,
                    reference_id=str(invoice.id),
                    reference_type="invoice",
                    user_id=user_id,
                )

        if invoice.invoice_type == InvoiceType.CASH:
            from app.services.cash import cash_service

            cash_rows = await CashTransaction.find(
                CashTransaction.business_id == business_obj_id,
                CashTransaction.reference_type == "invoice",
                CashTransaction.reference_id == invoice.id,
            ).to_list()
            if cash_rows:
                # Recompute the snapshot for both the old and the new date so an
                # edited amount or moved date propagates through the daily chain
                # (previously the leg was mutated but the balance never re-derived).
                affected_dates = {row.date.date() for row in cash_rows}
                for row in cash_rows:
                    row.amount = next_total
                    row.date = next_date
                    row.remarks = f"Invoice {invoice.invoice_number}"
                    await row.save()
                affected_dates.add(next_date.date())
                for affected_date in sorted(affected_dates):
                    await cash_service._update_daily_balance(business_id, affected_date)
            else:
                await cash_service.create_transaction(
                    business_id=business_id,
                    transaction_type="cash_in",
                    amount=next_total,
                    date=next_date,
                    source="sales",
                    remarks=f"Invoice {invoice.invoice_number}",
                    reference_id=str(invoice.id),
                    reference_type="invoice",
                    user_id=user_id,
                )
        elif invoice.customer_id:
            credit_rows = await CustomerTransaction.find(
                CustomerTransaction.business_id == business_obj_id,
                CustomerTransaction.reference_type == "invoice",
                CustomerTransaction.reference_id == invoice.id,
                CustomerTransaction.transaction_type == "credit",
            ).to_list()
            if credit_rows:
                for row in credit_rows:
                    row.amount = next_total
                    row.date = next_date
                    row.remarks = f"Invoice {invoice.invoice_number}"
                    await row.save()
            else:
                user_obj_id = None
                if user_id:
                    try:
                        user_obj_id = PydanticObjectId(user_id)
                    except (ValueError, TypeError):
                        user_obj_id = None
                await CustomerTransaction(
                    business_id=business_obj_id,
                    customer_id=invoice.customer_id,
                    transaction_type="credit",
                    amount=next_total,
                    date=next_date,
                    reference_id=invoice.id,
                    reference_type="invoice",
                    remarks=f"Invoice {invoice.invoice_number}",
                    created_by_user_id=user_obj_id,
                ).insert()

            from app.services.customer import customer_service

            await customer_service._update_customer_balance(
                business_id,
                str(invoice.customer_id),
            )

        logger.info(
            "invoice_updated",
            business_id=business_id,
            invoice_id=str(invoice.id),
        )
        return invoice

    @staticmethod
    @transactional
    async def delete_invoice(invoice_id: str, business_id: str) -> None:
        """Delete invoice and reverse related side-effects."""
        invoice = await InvoiceService.get_invoice(invoice_id, business_id)

        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        if invoice.invoice_type == InvoiceType.CREDIT:
            payment_rows = await CustomerTransaction.find(
                CustomerTransaction.business_id == business_obj_id,
                CustomerTransaction.reference_type == "invoice",
                CustomerTransaction.reference_id == invoice.id,
                CustomerTransaction.transaction_type == "payment",
            ).to_list()
            if payment_rows:
                raise BusinessLogicError(
                    "Cannot delete an invoice that has payment entries. "
                    "Delete linked payments first."
                )

        await InvoiceService._reverse_invoice_inventory_effects(
            business_obj_id=business_obj_id,
            invoice_obj_id=invoice.id,
        )
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()

        # Capture the dates of the cash legs before deleting them so we can
        # recompute the affected daily balance snapshots (otherwise the cached
        # CashBalance keeps counting the deleted cash, overstating the balance).
        cash_legs = await CashTransaction.find(
            CashTransaction.business_id == business_obj_id,
            CashTransaction.reference_type == "invoice",
            CashTransaction.reference_id == invoice.id,
        ).to_list()
        affected_cash_dates = {leg.date.date() for leg in cash_legs}

        await CashTransaction.find(
            CashTransaction.business_id == business_obj_id,
            CashTransaction.reference_type == "invoice",
            CashTransaction.reference_id == invoice.id,
        ).delete()

        if affected_cash_dates:
            from app.services.cash import cash_service

            for affected_date in affected_cash_dates:
                await cash_service._update_daily_balance(business_id, affected_date)

        if invoice.invoice_type == InvoiceType.CREDIT and invoice.customer_id:
            await CustomerTransaction.find(
                CustomerTransaction.business_id == business_obj_id,
                CustomerTransaction.reference_type == "invoice",
                CustomerTransaction.reference_id == invoice.id,
                CustomerTransaction.transaction_type == "credit",
            ).delete()

        await invoice.delete()

        if invoice.invoice_type == InvoiceType.CREDIT and invoice.customer_id:
            from app.services.customer import customer_service

            # After the delete, so general payments move to the next invoices.
            await customer_service._update_customer_balance(
                business_id,
                str(invoice.customer_id),
            )

        logger.info(
            "invoice_deleted",
            business_id=business_id,
            invoice_id=invoice_id,
        )

    @staticmethod
    async def get_invoice(invoice_id: str, business_id: str) -> Invoice:
        """Get invoice by ID."""
        try:
            invoice_obj_id = PydanticObjectId(invoice_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Invoice not found")

        invoice = await Invoice.find_one(
            Invoice.id == invoice_obj_id,
            Invoice.business_id == business_obj_id,
        )

        if not invoice:
            raise NotFoundError("Invoice not found")

        # Note: Items are loaded separately in the endpoint, not here
        # This keeps the Invoice model clean and avoids Pydantic validation issues

        return invoice

    @staticmethod
    async def list_invoices(
        business_id: str,
        start_date: Optional[datetime] = None,
        end_date: Optional[datetime] = None,
        customer_id: Optional[str] = None,
        invoice_type: Optional[str] = None,
        is_paid: Optional[bool] = None,
        limit: int = 100,
        offset: int = 0,
    ) -> List[Invoice]:
        """List invoices."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        query = Invoice.find(Invoice.business_id == business_obj_id)

        if start_date:
            query = query.find(Invoice.date >= start_date)
        if end_date:
            query = query.find(Invoice.date <= end_date)
        if customer_id:
            try:
                customer_obj_id = PydanticObjectId(customer_id)
                query = query.find(Invoice.customer_id == customer_obj_id)
            except (ValueError, TypeError):
                pass
        if invoice_type:
            query = query.find(Invoice.invoice_type == InvoiceType(invoice_type))
        if is_paid is not None:
            # Note: MongoDB doesn't support direct field comparison in queries like this
            # We'll filter after fetching
            pass

        invoices = await query.sort("-date").skip(offset).limit(limit).to_list()

        # Filter by is_paid if needed
        if is_paid is not None:
            if is_paid:
                invoices = [inv for inv in invoices if inv.paid_amount >= inv.total_amount]
            else:
                invoices = [inv for inv in invoices if inv.paid_amount < inv.total_amount]

        # Note: Items are not loaded here since list endpoint only returns summary info
        # Items are loaded separately in get_invoice endpoint when needed

        return invoices

    @staticmethod
    async def get_unpaid_invoices(
        business_id: str,
        customer_id: Optional[str] = None,
        limit: int = 100,
        offset: int = 0,
    ) -> List[Invoice]:
        """Get unpaid invoices (credit invoices with paid_amount < total_amount)."""
        return await InvoiceService.list_invoices(
            business_id=business_id,
            customer_id=customer_id,
            invoice_type="credit",
            is_paid=False,
            limit=limit,
            offset=offset,
        )

    @staticmethod
    def is_invoice_paid(invoice: Invoice) -> bool:
        """Check if invoice is fully paid."""
        return invoice.paid_amount >= invoice.total_amount

    @staticmethod
    def get_invoice_balance(invoice: Invoice) -> Decimal:
        """Get remaining balance on invoice."""
        return max(Decimal("0.00"), invoice.total_amount - invoice.paid_amount)


# Singleton instance
invoice_service = InvoiceService()
