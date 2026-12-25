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


BUSINESS_OWNER_PHONE_INDEX = "owner_user_id_1_phone_1"


async def prepare_business_owner_phone(database: AsyncIOMotorDatabase) -> None:
    """Record each business's owner and make the phone unique per owner.

    Businesses created before owner_user_id existed get it from their owner
    membership. The unique index is only built when the data allows it: an
    owner who already has two businesses on one phone is logged for a manual
    fix rather than stopping the server, and the service check still blocks
    any new duplicate.
    """
    if "businesses" not in await database.list_collection_names():
        return
    businesses = database["businesses"]

    backfilled = 0
    async for membership in database["user_memberships"].find(
        {"role": "owner"}, {"business_id": 1, "user_id": 1}
    ).sort("created_at", 1):
        result = await businesses.update_one(
            {"_id": membership["business_id"], "owner_user_id": None},
            {"$set": {"owner_user_id": membership["user_id"]}},
        )
        backfilled += result.modified_count
    if backfilled:
        logger.info("business_owner_backfilled", count=backfilled)

    if BUSINESS_OWNER_PHONE_INDEX in await businesses.index_information():
        return
    duplicates = [
        group["_id"]
        async for group in businesses.aggregate(
            [
                {"$match": {"phone": {"$type": "string"}, "owner_user_id": {"$type": "objectId"}}},
                {"$group": {"_id": {"owner": "$owner_user_id", "phone": "$phone"}, "count": {"$sum": 1}}},
                {"$match": {"count": {"$gt": 1}}},
            ]
        )
    ]
    if duplicates:
        logger.error(
            "business_owner_phone_duplicates",
            count=len(duplicates),
            owners=[str(d["owner"]) for d in duplicates],
        )
        return
    await businesses.create_index(
        [("owner_user_id", 1), ("phone", 1)],
        name=BUSINESS_OWNER_PHONE_INDEX,
        unique=True,
        partialFilterExpression={
            "phone": {"$type": "string"},
            "owner_user_id": {"$type": "objectId"},
        },
    )


async def backfill_phone_hashes(database: AsyncIOMotorDatabase) -> None:
    """Give contacts saved before phone search existed their phone hash."""
    from app.core.security import decrypt_data, phone_lookup_hash

    for collection in ("customers", "suppliers"):
        if collection not in await database.list_collection_names():
            continue
        rows = database[collection]
        filled = 0
        async for row in rows.find(
            {"phone": {"$nin": [None, ""]}, "phone_hash": None}, {"phone": 1}
        ):
            await rows.update_one(
                {"_id": row["_id"]},
                {"$set": {"phone_hash": phone_lookup_hash(decrypt_data(row["phone"])) or ""}},
            )
            filled += 1
        if filled:
            logger.info("phone_hash_backfilled", collection=collection, count=filled)
