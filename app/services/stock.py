"""Stock management service."""
from datetime import datetime, timezone
from typing import Optional
from decimal import Decimal
from beanie import PydanticObjectId

from app.core.exceptions import NotFoundError, BusinessLogicError, ValidationError
from app.models.item import Item, InventoryTransaction, InventoryTransactionType, LowStockAlert, ItemUnit
from app.core.logging import get_logger
from app.core.transactions import transactional

logger = get_logger(__name__)


class StockService:
    """Stock management service."""

    @staticmethod
    @transactional
    async def create_item(
        business_id: str,
        name: str,
        purchase_price: Decimal,
        sale_price: Decimal,
        unit: str,
        opening_stock: Decimal = Decimal("0.000"),
        description: Optional[str] = None,
        min_stock_threshold: Optional[Decimal] = None,
    ) -> Item:
        """Create a new item."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        item = Item(
            business_id=business_obj_id,
            name=name,
            purchase_price=purchase_price,
            sale_price=sale_price,
            unit=ItemUnit(unit),
            opening_stock=opening_stock,
            current_stock=opening_stock,
            description=description,
            min_stock_threshold=min_stock_threshold,
            is_active=True,
        )
        await item.insert()
        await StockService.refresh_low_stock_alert(item)

        logger.info("item_created", business_id=business_id, item_id=str(item.id), name=name)
        return item

    @staticmethod
    @transactional
    async def update_item(
        item_id: str,
        business_id: str,
        name: Optional[str] = None,
        purchase_price: Optional[Decimal] = None,
        sale_price: Optional[Decimal] = None,
        unit: Optional[str] = None,
        description: Optional[str] = None,
        is_active: Optional[bool] = None,
        min_stock_threshold: Optional[Decimal] = None,
        clear_min_stock_threshold: bool = False,
    ) -> Item:
        """Update an item.

        ``None`` leaves a field as it is. ``clear_min_stock_threshold`` removes
        the item's own threshold so the default low-stock level applies again.
        """
        try:
            item_obj_id = PydanticObjectId(item_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Item not found")

        item = await Item.find_one(
            Item.id == item_obj_id,
            Item.business_id == business_obj_id,
        )

        if not item:
            raise NotFoundError("Item not found")

        if name is not None:
            item.name = name
        if purchase_price is not None:
            item.purchase_price = purchase_price
        if sale_price is not None:
            item.sale_price = sale_price
        if unit is not None:
            item.unit = ItemUnit(unit)
        if description is not None:
            item.description = description
        if is_active is not None:
            item.is_active = is_active
        if clear_min_stock_threshold:
            item.min_stock_threshold = None
        elif min_stock_threshold is not None:
            item.min_stock_threshold = min_stock_threshold

        await item.save()
        await StockService.refresh_low_stock_alert(item)

        logger.info("item_updated", business_id=business_id, item_id=item_id)
        return item

    @staticmethod
    async def get_item(item_id: str, business_id: str) -> Item:
        """Get item by ID."""
        try:
            item_obj_id = PydanticObjectId(item_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Item not found")

        item = await Item.find_one(
            Item.id == item_obj_id,
            Item.business_id == business_obj_id,
        )

        if not item:
            raise NotFoundError("Item not found")

        return item

    @staticmethod
    async def list_items(
        business_id: str,
        is_active: Optional[bool] = None,
        search: Optional[str] = None,
        limit: int = 100,
        offset: int = 0,
    ) -> list[Item]:
        """List items."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        query = Item.find(Item.business_id == business_obj_id)

        if is_active is not None:
            query = query.find(Item.is_active == is_active)
        if search:
            import re
            search_regex = re.compile(re.escape(search), re.IGNORECASE)
            query = query.find(
                (Item.name == search_regex)
            )

        items = await query.sort("+name").skip(offset).limit(limit).to_list()
        return items

    @staticmethod
    @transactional
    async def create_inventory_transaction(
        business_id: str,
        item_id: str,
        transaction_type: str,
        quantity: Decimal,
        date: datetime,
        unit_price: Optional[Decimal] = None,
        reference_id: Optional[str] = None,
        reference_type: Optional[str] = None,
        remarks: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> InventoryTransaction:
        """Create an inventory transaction."""
        # Get item
        item = await StockService.get_item(item_id, business_id)

        try:
            business_obj_id = PydanticObjectId(business_id)
            item_obj_id = PydanticObjectId(item_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business or item ID format",
                {
                    "business_id": [f"'{business_id}' is not a valid ObjectId"],
                    "item_id": [f"'{item_id}' is not a valid ObjectId"],
                },
            )

        user_obj_id = None
        if user_id:
            try:
                user_obj_id = PydanticObjectId(user_id)
            except (ValueError, TypeError):
                pass

        ref_obj_id = None
        if reference_id:
            try:
                ref_obj_id = PydanticObjectId(reference_id)
            except (ValueError, TypeError):
                pass

        # Compute and validate the resulting stock BEFORE persisting anything, so
        # a rejected movement never leaves an orphan ledger row that would make
        # the inventory ledger disagree with current_stock.
        if transaction_type == "stock_in":
            new_stock = item.current_stock + quantity
        elif transaction_type == "stock_out":
            if item.current_stock < quantity:
                raise BusinessLogicError(f"Insufficient stock. Available: {item.current_stock}")
            new_stock = item.current_stock - quantity
        elif transaction_type == "wastage":
            if item.current_stock < quantity:
                raise BusinessLogicError(f"Insufficient stock for wastage. Available: {item.current_stock}")
            new_stock = item.current_stock - quantity
        elif transaction_type == "adjustment":
            # Adjustment sets the stock to an absolute value (can be up or down).
            new_stock = quantity
        else:
            new_stock = item.current_stock

        # Create transaction (validation passed)
        transaction = InventoryTransaction(
            business_id=business_obj_id,
            item_id=item_obj_id,
            transaction_type=InventoryTransactionType(transaction_type),
            quantity=quantity,
            unit_price=unit_price,
            date=date,
            reference_id=ref_obj_id,
            reference_type=reference_type,
            remarks=remarks,
            created_by_user_id=user_obj_id,
        )
        await transaction.insert()

        item.current_stock = new_stock
        await item.save()
        await StockService.refresh_low_stock_alert(item)

        logger.info(
            "inventory_transaction_created",
            business_id=business_id,
            item_id=item_id,
            transaction_type=transaction_type,
            quantity=str(quantity),
        )

        return transaction

    @staticmethod
    async def refresh_low_stock_alert(item: Item) -> None:
        """Open, update or auto-resolve the item's low-stock alert.

        The item's ``min_stock_threshold`` is used when set; otherwise an alert is
        raised only when the item runs out of stock.
        """
        threshold = (
            item.min_stock_threshold
            if item.min_stock_threshold is not None
            else Decimal("0")
        )
        alert = await LowStockAlert.find_one(
            LowStockAlert.business_id == item.business_id,
            LowStockAlert.item_id == item.id,
            LowStockAlert.is_resolved == False,
        )

        if item.is_active and item.current_stock <= threshold:
            if alert:
                alert.current_stock = item.current_stock
                alert.threshold = threshold
                await alert.save()
            else:
                await LowStockAlert(
                    business_id=item.business_id,
                    item_id=item.id,
                    current_stock=item.current_stock,
                    threshold=threshold,
                    is_resolved=False,
                ).insert()
        elif alert:
            alert.current_stock = item.current_stock
            alert.is_resolved = True
            alert.resolved_at = datetime.now(timezone.utc)
            await alert.save()

    @staticmethod
    async def list_low_stock_alerts(
        business_id: str,
        is_resolved: Optional[bool] = None,
    ) -> list[LowStockAlert]:
        """List low stock alerts."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )

        query = LowStockAlert.find(LowStockAlert.business_id == business_obj_id)

        if is_resolved is not None:
            query = query.find(LowStockAlert.is_resolved == is_resolved)

        alerts = await query.sort("-created_at").to_list()
        return alerts

    @staticmethod
    async def resolve_low_stock_alert(alert_id: str, business_id: str) -> None:
        """Resolve a low stock alert."""
        try:
            alert_obj_id = PydanticObjectId(alert_id)
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise NotFoundError("Alert not found")

        alert = await LowStockAlert.find_one(
            LowStockAlert.id == alert_obj_id,
            LowStockAlert.business_id == business_obj_id,
        )

        if not alert:
            raise NotFoundError("Alert not found")

        alert.is_resolved = True
        alert.resolved_at = datetime.now(timezone.utc)
        await alert.save()


# Singleton instance
stock_service = StockService()
