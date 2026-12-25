"""Atomic per-business sequences stored in the counters collection."""
from typing import Awaitable, Callable

from motor.motor_asyncio import AsyncIOMotorDatabase
from pymongo import ReturnDocument

from app.core.transactions import current_session


async def next_sequence(
    database: AsyncIOMotorDatabase, key: str, seed: Callable[[], Awaitable[int]]
) -> int:
    """Return the next value of ``key``, starting after ``await seed()``.

    ``seed`` runs only when the counter does not exist yet, so numbering
    continues after records created before the counter. Concurrent callers
    each get a distinct value: the increment is a single atomic update and the
    seed uses $max, which is safe to apply twice.
    """
    counters = database["counters"]
    session = current_session()  # a rolled-back invoice gives its number back
    doc = await counters.find_one_and_update(
        {"_id": key}, {"$inc": {"seq": 1}}, return_document=ReturnDocument.AFTER, session=session
    )
    if doc is None:
        await counters.update_one(
            {"_id": key}, {"$max": {"seq": await seed()}}, upsert=True, session=session
        )
        doc = await counters.find_one_and_update(
            {"_id": key}, {"$inc": {"seq": 1}}, return_document=ReturnDocument.AFTER, session=session
        )
    return int(doc["seq"])
