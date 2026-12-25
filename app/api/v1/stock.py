"""Stock management endpoints."""
from typing import List, Optional
from decimal import Decimal
from fastapi import APIRouter, Depends, Query

from app.api.dependencies import (
    get_current_user,
    get_current_business,
    require_permission,
)
from app.models.user import User
from app.models.business import Business
from app.models.item import Item
from beanie.operators import In
from app.core.exceptions import AuthorizationError
from app.core.permissions import can_access
from app.schemas.stock import (
    ItemCreate,
    ItemUpdate,
    ItemResponse,
    InventoryTransactionCreate,
    InventoryTransactionResponse,
    LowStockAlertResponse,
)
from app.services.stock import stock_service

router = APIRouter(prefix="/stock", tags=["Stock Management"])


def _to_item_response(item: Item, *, can_view_purchase_price: bool) -> ItemResponse:
    return ItemResponse(
        id=str(item.id),
        name=item.name,
        purchase_price=item.purchase_price if can_view_purchase_price else Decimal("0.00"),
        sale_price=item.sale_price,
        unit=item.unit.value,
        opening_stock=item.opening_stock,
        current_stock=item.current_stock,
        min_stock_threshold=item.min_stock_threshold,
        is_active=item.is_active,
        description=item.description,
    )


@router.post("/items", response_model=ItemResponse, status_code=201)
async def create_item(
    data: ItemCreate,
    current_business: Business = Depends(get_current_business),
    permissions: dict = Depends(require_permission("stock", "edit")),
):
    """Create a new item."""
    item = await stock_service.create_item(
        business_id=str(current_business.id),
        name=data.name,
        purchase_price=data.purchase_price,
        sale_price=data.sale_price,
        unit=data.unit,
        opening_stock=data.opening_stock,
        description=data.description,
        min_stock_threshold=data.min_stock_threshold,
    )
    # Convert ObjectId to string for response
    return _to_item_response(
        item,
        can_view_purchase_price=can_access(
            permissions, resource="purchase_price", action="view"
        ),
    )


@router.get("/items", response_model=List[ItemResponse])
async def list_items(
    is_active: Optional[bool] = Query(None),
    search: Optional[str] = Query(None),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    current_business: Business = Depends(get_current_business),
    permissions: dict = Depends(require_permission("stock", "view")),
):
    """List items."""
    items = await stock_service.list_items(
        business_id=str(current_business.id),
        is_active=is_active,
        search=search,
        limit=limit,
        offset=offset,
    )
    # Convert ObjectIds to strings for response
    can_view_purchase_price = can_access(
        permissions,
        resource="purchase_price",
        action="view",
    )
    return [
        _to_item_response(item, can_view_purchase_price=can_view_purchase_price)
        for item in items
    ]


@router.get("/items/{item_id}", response_model=ItemResponse)
async def get_item(
    item_id: str,
    current_business: Business = Depends(get_current_business),
    permissions: dict = Depends(require_permission("stock", "view")),
):
    """Get item details."""
    item = await stock_service.get_item(item_id, str(current_business.id))
    # Convert ObjectId to string for response
    return _to_item_response(
        item,
        can_view_purchase_price=can_access(
            permissions, resource="purchase_price", action="view"
        ),
    )


@router.patch("/items/{item_id}", response_model=ItemResponse)
async def update_item(
    item_id: str,
    data: ItemUpdate,
    current_business: Business = Depends(get_current_business),
    permissions: dict = Depends(require_permission("stock", "edit")),
):
    """Update an item."""
    can_view_purchase_price = can_access(
        permissions, resource="purchase_price", action="view"
    )
    # A member who sees costs masked as zero must not overwrite the real one.
    if data.purchase_price is not None and not can_view_purchase_price:
        raise AuthorizationError("You do not have permission to change purchase prices")
    item = await stock_service.update_item(
        item_id=item_id,
        business_id=str(current_business.id),
        name=data.name,
        purchase_price=data.purchase_price,
        sale_price=data.sale_price,
        unit=data.unit,
        description=data.description,
        is_active=data.is_active,
        min_stock_threshold=data.min_stock_threshold,
        clear_min_stock_threshold=(
            "min_stock_threshold" in data.model_fields_set
            and data.min_stock_threshold is None
        ),
    )
    return _to_item_response(item, can_view_purchase_price=can_view_purchase_price)


@router.post("/transactions", response_model=InventoryTransactionResponse, status_code=201)
async def create_inventory_transaction(
    data: InventoryTransactionCreate,
    current_business: Business = Depends(get_current_business),
    current_user: User = Depends(get_current_user),
    _: dict = Depends(require_permission("stock", "edit")),
):
    """Create an inventory transaction."""
    transaction = await stock_service.create_inventory_transaction(
        business_id=str(current_business.id),
        item_id=str(data.item_id),
        transaction_type=data.transaction_type,
        quantity=data.quantity,
        date=data.date,
        unit_price=data.unit_price,
        reference_id=str(data.reference_id) if data.reference_id else None,
        reference_type=data.reference_type,
        remarks=data.remarks,
        user_id=str(current_user.id),
    )
    # Convert ObjectIds to strings for response
    return InventoryTransactionResponse(
        id=str(transaction.id),
        item_id=str(transaction.item_id),
        transaction_type=transaction.transaction_type.value,
        quantity=transaction.quantity,
        unit_price=transaction.unit_price,
        date=transaction.date,
        reference_id=str(transaction.reference_id) if transaction.reference_id else None,
        reference_type=transaction.reference_type,
        remarks=transaction.remarks,
        created_at=transaction.created_at,
    )


@router.get("/alerts", response_model=List[LowStockAlertResponse])
async def list_low_stock_alerts(
    is_resolved: Optional[bool] = Query(None),
    current_business: Business = Depends(get_current_business),
    _: dict = Depends(require_permission("stock", "view")),
):
    """List low stock alerts."""
    alerts = await stock_service.list_low_stock_alerts(
        business_id=str(current_business.id),
        is_resolved=is_resolved,
    )
    # Load all items in one query
    result = []
    if alerts:
        item_ids = [alert.item_id for alert in alerts]
        items = await Item.find(In(Item.id, item_ids)).to_list()
        items_dict = {item.id: item.name for item in items}
        
        for alert in alerts:
            result.append({
                "id": str(alert.id),
                "item_id": str(alert.item_id),
                "item_name": items_dict.get(alert.item_id, "Unknown"),
                "current_stock": alert.current_stock,
                "threshold": alert.threshold,
                "is_resolved": alert.is_resolved,
                "created_at": alert.created_at,
            })
    return result


@router.post("/alerts/{alert_id}/resolve", status_code=200)
async def resolve_low_stock_alert(
    alert_id: str,
    current_business: Business = Depends(get_current_business),
    _: dict = Depends(require_permission("stock", "edit")),
):
    """Resolve a low stock alert."""
    await stock_service.resolve_low_stock_alert(alert_id, str(current_business.id))
    return {"message": "Alert resolved"}
