"""Idempotent data fixes that must run before Beanie builds indexes.

Each step is safe to run on every startup: it checks the current state and
does nothing once the database is already in shape.
"""
from motor.motor_asyncio import AsyncIOMotorDatabase

from app.core.logging import get_logger

logger = get_logger(__name__)

DEVICE_COMPOUND_KEY = {"business_id": 1, "device_id": 1}


async def prepare_invoice_indexes(database: AsyncIOMotorDatabase) -> None:
    """Invoice numbers restart at INV-000001 in every business, so the old
    global unique index on invoice_number has to go before Beanie builds the
    per-business one."""
    if "invoices" not in await database.list_collection_names():
        return
    invoices = database["invoices"]
    for name, info in (await invoices.index_information()).items():
        if dict(info.get("key", [])) == {"invoice_number": 1} and info.get("unique"):
            await invoices.drop_index(name)
            logger.info("invoice_index_dropped", index=name, reason="global_unique")


async def prepare_device_indexes(database: AsyncIOMotorDatabase) -> None:
    """Get the devices collection ready for a unique (business_id, device_id) index.

    A phone may be registered under several businesses, so device_id alone must
    not be unique. Older deployments may hold a global unique index on device_id
    (which blocks a second business on the same phone), a non-unique compound
    index under the same key, or duplicate rows that would make the unique
    index fail to build and stop the server from starting.
    """
    if "devices" not in await database.list_collection_names():
        return
    devices = database["devices"]

    indexes = await devices.index_information()
    for name, info in indexes.items():
        keys = dict(info.get("key", []))
        if keys == {"device_id": 1} and info.get("unique"):
            await devices.drop_index(name)
            logger.info("device_index_dropped", index=name, reason="global_unique")
        elif keys == DEVICE_COMPOUND_KEY and not info.get("unique"):
            await devices.drop_index(name)
            logger.info("device_index_dropped", index=name, reason="not_unique")

    pipeline = [
        {"$sort": {"updated_at": -1, "_id": -1}},
        {
            "$group": {
                "_id": {"business_id": "$business_id", "device_id": "$device_id"},
                "ids": {"$push": "$_id"},
                "count": {"$sum": 1},
            }
        },
        {"$match": {"count": {"$gt": 1}}},
    ]
    removed = 0
    async for group in devices.aggregate(pipeline):
        stale_ids = group["ids"][1:]  # keep the most recently updated row
        result = await devices.delete_many({"_id": {"$in": stale_ids}})
        removed += result.deleted_count
    if removed:
        logger.warning("device_duplicates_removed", count=removed)
