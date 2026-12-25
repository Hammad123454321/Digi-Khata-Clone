"""Sync service: the change feed other devices pull.

Writes to tracked models leave rows in the change log (see SyncTracked).
A pull reads the log after the device's cursor and sends each changed
entity as it is now, shaped like the REST responses the app already reads,
and only the kinds of entity the member is allowed to view.
"""
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple

from beanie import PydanticObjectId
from beanie.operators import In

from app.core.exceptions import NotFoundError, ValidationError
from app.core.logging import get_logger
from app.core.permissions import can_access
from app.models.bank import BankAccount, BankTransaction, CashBankTransfer
from app.models.cash import CashTransaction
from app.models.customer import Customer, CustomerBalance, CustomerTransaction
from app.models.device import Device
from app.models.expense import Expense, ExpenseCategory
from app.models.invoice import Invoice, InvoiceItem
from app.models.item import InventoryTransaction, Item
from app.models.reminder import Reminder
from app.models.staff import Staff, StaffSalary
from app.models.supplier import Supplier, SupplierBalance, SupplierTransaction
from app.models.sync import SyncAction, SyncChangeLog
from app.schemas.sync import SyncChangeResponse

logger = get_logger(__name__)

# A change is offered only once it is this old, so a transaction that took
# its timestamp earlier but committed later is not skipped by the cursor.
SETTLE_DELAY = timedelta(seconds=5)

# entity type -> (model, permission resource needed to view it)
ENTITIES: Dict[str, Tuple[type, str]] = {
    "customer": (Customer, "customers"),
    "customer_transaction": (CustomerTransaction, "customers"),
    "invoice": (Invoice, "invoices"),
    "item": (Item, "stock"),
    "inventory_transaction": (InventoryTransaction, "stock"),
    "supplier": (Supplier, "suppliers"),
    "supplier_transaction": (SupplierTransaction, "suppliers"),
    "expense_category": (ExpenseCategory, "expenses"),
    "expense": (Expense, "expenses"),
    "cash_transaction": (CashTransaction, "cash"),
    "bank_account": (BankAccount, "cash"),
    "bank_transaction": (BankTransaction, "cash"),
    "cash_bank_transfer": (CashBankTransfer, "cash"),
    "staff": (Staff, "team"),
    "staff_salary": (StaffSalary, "team"),
    "reminder": (Reminder, "customers"),
}

_REMINDER_RESOURCE = {"customer": "customers", "supplier": "suppliers"}


def _encode_cursor(change: SyncChangeLog) -> str:
    stamp = change.sync_timestamp
    if stamp.tzinfo is None:
        stamp = stamp.replace(tzinfo=timezone.utc)
    return f"{stamp.isoformat()}|{change.id}"


def _decode_cursor(cursor: Optional[str]) -> Optional[Tuple[datetime, PydanticObjectId]]:
    """(timestamp, change id) from a cursor; older cursors carry only the time."""
    if not cursor:
        return None
    stamp_text, _, change_id = cursor.partition("|")
    try:
        stamp = datetime.fromisoformat(stamp_text.replace("Z", "+00:00"))
        if stamp.tzinfo is None:
            stamp = stamp.replace(tzinfo=timezone.utc)
        last_id = PydanticObjectId(change_id) if change_id else PydanticObjectId("f" * 24)
    except (ValueError, TypeError):
        return None
    return stamp, last_id


def _plain(doc: Any, *drop: str) -> Dict[str, Any]:
    data = doc.model_dump(mode="json", exclude={"revision_id", *drop})
    data["id"] = str(doc.id)
    return data


async def _snapshots(
    entity_type: str, docs: List[Any], permissions: Dict[str, str]
) -> Dict[PydanticObjectId, Dict[str, Any]]:
    """The REST-shaped payload of each document, or nothing for one the
    member may not see."""
    if not docs:
        return {}
    ids = [doc.id for doc in docs]
    out: Dict[PydanticObjectId, Dict[str, Any]] = {}
    sees_cost = can_access(permissions, resource="purchase_price", action="view")

    if entity_type in ("customer", "supplier"):
        balance_model = CustomerBalance if entity_type == "customer" else SupplierBalance
        key = f"{entity_type}_id"
        balances = {
            getattr(row, key): row.balance
            for row in await balance_model.find(In(getattr(balance_model, key), ids)).to_list()
        }
        for doc in docs:
            data = _plain(doc, "phone_hash")
            data["phone"] = doc.get_phone()
            data["email"] = doc.get_email()
            data["balance"] = str(balances.get(doc.id, "0.00"))
            out[doc.id] = data
    elif entity_type == "staff":
        for doc in docs:
            data = _plain(doc)
            data["phone"] = doc.get_phone()
            data["email"] = doc.get_email()
            out[doc.id] = data
    elif entity_type == "bank_account":
        for doc in docs:
            data = _plain(doc)
            data["account_number"] = doc.get_account_number()
            data["account_holder_name"] = doc.get_account_holder_name()
            out[doc.id] = data
    elif entity_type == "item":
        for doc in docs:
            data = _plain(doc)
            if not sees_cost:
                data["purchase_price"] = "0.00"
            out[doc.id] = data
    elif entity_type == "invoice":
        lines: Dict[PydanticObjectId, List[Dict[str, Any]]] = {}
        for line in await InvoiceItem.find(In(InvoiceItem.invoice_id, ids)).to_list():
            lines.setdefault(line.invoice_id, []).append(
                _plain(line) if sees_cost else _plain(line, "unit_cost")
            )
        for doc in docs:
            data = _plain(doc)
            data["items"] = lines.get(doc.id, [])
            out[doc.id] = data
    elif entity_type == "reminder":
        for doc in docs:
            resource = _REMINDER_RESOURCE.get(doc.entity_type)
            if not resource or not can_access(permissions, resource=resource, action="view"):
                continue
            model = Customer if doc.entity_type == "customer" else Supplier
            party = await model.get(doc.entity_id)
            data = _plain(doc)
            data["entity_name"] = party.name if party else None
            data["entity_phone"] = party.get_phone() if party else None
            out[doc.id] = data
    else:
        for doc in docs:
            out[doc.id] = _plain(doc)
    return out


class SyncService:
    """Sync service for handling pull operations."""

    @staticmethod
    def viewable_entity_types(permissions: Dict[str, str]) -> List[str]:
        return [
            entity_type
            for entity_type, (_, resource) in ENTITIES.items()
            if can_access(permissions, resource=resource, action="view")
        ]

    @staticmethod
    async def _device(business_obj_id: PydanticObjectId, device_id: str) -> Device:
        device = await Device.find_one(
            Device.business_id == business_obj_id,
            Device.device_id == device_id,
            Device.is_active == True,  # noqa: E712
        )
        if not device:
            raise NotFoundError("Device not found or inactive")
        return device

    @staticmethod
    def _log_query(
        business_obj_id: PydanticObjectId,
        entity_types: List[str],
        after: Optional[Tuple[datetime, PydanticObjectId]],
    ) -> Dict[str, Any]:
        query: Dict[str, Any] = {
            "business_id": business_obj_id,
            "entity_type": {"$in": entity_types},
            "sync_timestamp": {"$lte": datetime.now(timezone.utc) - SETTLE_DELAY},
        }
        if after:
            stamp, last_id = after
            query["$or"] = [
                {"sync_timestamp": {"$gt": stamp}},
                {"sync_timestamp": stamp, "_id": {"$gt": last_id}},
            ]
        return query

    @staticmethod
    async def pull_changes(
        business_id: str,
        device_id: str,
        permissions: Dict[str, str],
        cursor: Optional[str] = None,
        entity_types: Optional[List[str]] = None,
        limit: int = 100,
    ) -> Tuple[List[SyncChangeResponse], Optional[str], bool]:
        """Changes after the cursor (the request's, else the device's last one)."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )
        device = await SyncService._device(business_obj_id, device_id)

        allowed = SyncService.viewable_entity_types(permissions)
        if entity_types:
            allowed = [entity_type for entity_type in allowed if entity_type in entity_types]

        after = _decode_cursor(cursor or device.sync_cursor)
        rows = (
            await SyncChangeLog.find(SyncService._log_query(business_obj_id, allowed, after))
            .sort([("sync_timestamp", 1), ("_id", 1)])
            .limit(limit + 1)
            .to_list()
        )
        has_more = len(rows) > limit
        rows = rows[:limit]

        # One entry per entity: the state it is in now.
        latest: Dict[Tuple[str, PydanticObjectId], SyncChangeLog] = {}
        for row in rows:
            latest[(row.entity_type, row.entity_id)] = row

        by_type: Dict[str, List[PydanticObjectId]] = {}
        for entity_type, entity_id in latest:
            by_type.setdefault(entity_type, []).append(entity_id)
        snapshots: Dict[Tuple[str, PydanticObjectId], Dict[str, Any]] = {}
        hidden: set = set()
        for entity_type, ids in by_type.items():
            model = ENTITIES[entity_type][0]
            docs = await model.find(In(model.id, ids), model.business_id == business_obj_id).to_list()
            shaped = await _snapshots(entity_type, docs, permissions)
            for doc in docs:
                if doc.id in shaped:
                    snapshots[(entity_type, doc.id)] = shaped[doc.id]
                else:
                    hidden.add((entity_type, doc.id))

        changes: List[SyncChangeResponse] = []
        for key, row in sorted(latest.items(), key=lambda item: (item[1].sync_timestamp, item[1].id)):
            if key in hidden:
                continue
            entity_type, entity_id = key
            data = snapshots.get(key)
            action = row.action.value if data is not None else SyncAction.DELETE.value
            changes.append(
                SyncChangeResponse(
                    entity_type=entity_type,
                    entity_id=str(entity_id),
                    action=action,
                    data=data or {"id": str(entity_id)},
                    sync_timestamp=row.sync_timestamp,
                    change_id=str(row.id),
                )
            )

        next_cursor = _encode_cursor(rows[-1]) if rows else (cursor or device.sync_cursor)
        device.last_sync_at = datetime.now(timezone.utc)
        device.sync_cursor = next_cursor
        await device.save()

        logger.info(
            "sync_pull_completed",
            business_id=business_id,
            device_id=device_id,
            changes_count=len(changes),
            has_more=has_more,
        )
        return changes, next_cursor, has_more

    @staticmethod
    async def get_sync_status(
        business_id: str,
        device_id: str,
        permissions: Dict[str, str],
    ) -> Dict[str, Any]:
        """Sync status for a device: when it last pulled and what is waiting."""
        try:
            business_obj_id = PydanticObjectId(business_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid business ID format",
                {"business_id": [f"'{business_id}' is not a valid ObjectId"]},
            )
        device = await Device.find_one(
            Device.business_id == business_obj_id,
            Device.device_id == device_id,
        )
        if not device:
            raise NotFoundError("Device not found")

        pending = await SyncChangeLog.find(
            SyncService._log_query(
                business_obj_id,
                SyncService.viewable_entity_types(permissions),
                _decode_cursor(device.sync_cursor),
            )
        ).count()
        return {
            "last_sync_at": device.last_sync_at,
            "sync_cursor": device.sync_cursor,
            "pending_changes_count": pending,
            "device_id": device.device_id,
            "is_active": device.is_active,
        }


# Service instance
sync_service = SyncService()
