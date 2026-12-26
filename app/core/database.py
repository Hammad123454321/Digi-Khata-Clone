"""Database configuration and connection management for MongoDB."""
from typing import Optional
from motor.motor_asyncio import AsyncIOMotorClient
from beanie import init_beanie
from beanie.odm.documents import Document

from app.core.config import get_settings
from app.core.logging import get_logger
from app.core.transactions import configure_transactions
from app.core.migrations import (
    backfill_phone_hashes,
    prepare_business_owner_phone,
    prepare_device_indexes,
    prepare_invoice_indexes,
)

settings = get_settings()
logger = get_logger(__name__)

_client: Optional[AsyncIOMotorClient] = None


def get_client() -> AsyncIOMotorClient:
    """Get or create MongoDB client."""
    global _client
    if _client is None:
        _client = AsyncIOMotorClient(
            settings.MONGODB_URL,
            serverSelectionTimeoutMS=5000,
        )
        if hasattr(_client, "delegate") and hasattr(_client.delegate, "append_metadata"):
            _client.append_metadata = _client.delegate.append_metadata
    return _client


async def init_db() -> None:
    """Initialize database connection and Beanie."""
    import asyncio
    from app.models import __all__ as models_list
    
    client = get_client()
    max_retries = 5
    retry_delay = 2
    
    # Database named in the URL path wins; otherwise use MONGODB_DATABASE.
    database = client.get_default_database(default=settings.MONGODB_DATABASE)
    database_name = database.name

    for attempt in range(1, max_retries + 1):
        try:
            await client.admin.command("ping")

            await prepare_device_indexes(database)
            await prepare_invoice_indexes(database)
            await prepare_business_owner_phone(database)
            await backfill_phone_hashes(database)
            await init_beanie(
                database=database,
                document_models=models_list,
            )
            await configure_transactions(database)
            logger.info("database_initialized_successfully", database=database_name)
            return
        except Exception as e:
            if attempt < max_retries:
                logger.warning(
                    "database_connection_retry",
                    attempt=attempt,
                    max_retries=max_retries,
                    error=str(e),
                    delay=retry_delay,
                )
                await asyncio.sleep(retry_delay)
            else:
                logger.error(
                    "database_connection_failed",
                    attempts=max_retries,
                    error=str(e),
                    database_url=settings.MONGODB_URL.split("@")[-1] if "@" in settings.MONGODB_URL else "hidden",
                )
                raise ConnectionError(
                    f"Failed to connect to MongoDB after {max_retries} attempts. "
                    f"Please ensure MongoDB is running and accessible. "
                    f"Error: {str(e)}"
                ) from e


async def close_db() -> None:
    """Close database connections."""
    global _client
    if _client:
        _client.close()
        _client = None
