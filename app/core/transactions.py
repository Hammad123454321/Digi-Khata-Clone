"""MongoDB transactions for writes that touch more than one document.

A service function marked @transactional runs inside one transaction: an
invoice, its lines, the stock it moves and the money it records are saved
together or not at all. Every model call made while it runs joins the
transaction on its own (see BaseModel), so the services do not pass the
session around.

Transactions need a replica set. On a standalone server the functions run
as before, without a transaction, and startup logs a warning.
"""
from contextvars import ContextVar
from functools import wraps
from typing import Any, Awaitable, Callable, Optional, TypeVar

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorClientSession, AsyncIOMotorDatabase

from app.core.logging import get_logger

logger = get_logger(__name__)

T = TypeVar("T")

_session: ContextVar[Optional[AsyncIOMotorClientSession]] = ContextVar("mongo_session", default=None)
_client: Optional[AsyncIOMotorClient] = None


def current_session() -> Optional[AsyncIOMotorClientSession]:
    """The transaction the current call runs in, if any."""
    return _session.get()


async def configure_transactions(database: AsyncIOMotorDatabase) -> bool:
    """Turn transactions on when the server supports them. Returns whether it does."""
    global _client
    hello = await database.client.admin.command("hello")
    if hello.get("setName") or hello.get("msg") == "isdbgrid":
        _client = database.client
        return True
    _client = None
    logger.warning(
        "mongodb_transactions_unavailable",
        detail=(
            "MongoDB is not a replica set, so writes that span several documents "
            "are not atomic. Run MongoDB as a replica set in production."
        ),
    )
    return False


def transactional(fn: Callable[..., Awaitable[T]]) -> Callable[..., Awaitable[T]]:
    """Run the decorated coroutine as one transaction.

    A transaction already in progress is joined rather than nested. On a
    transient error (a write conflict, a primary step-down) the driver runs
    the whole function again, so it must not have effects outside MongoDB
    that cannot be repeated.
    """

    @wraps(fn)
    async def wrapper(*args: Any, **kwargs: Any) -> T:
        if _client is None or _session.get() is not None:
            return await fn(*args, **kwargs)

        async with await _client.start_session() as session:

            async def body(active: AsyncIOMotorClientSession) -> T:
                token = _session.set(active)
                try:
                    return await fn(*args, **kwargs)
                finally:
                    _session.reset(token)

            return await session.with_transaction(body)

    return wrapper
