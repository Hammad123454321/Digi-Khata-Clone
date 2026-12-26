"""Base model classes for Beanie."""
from datetime import datetime, timezone
from decimal import Decimal
from beanie import Delete, Document, Insert, Replace, Save, SaveChanges, Update, after_event
from pydantic import Field, ConfigDict, model_validator
from typing import Any, ClassVar

from app.core.transactions import current_session


class TimestampMixin:
    """Mixin for timestamp fields."""
    
    created_at: datetime = Field(
        default_factory=lambda: datetime.now(timezone.utc),
        description="Creation timestamp"
    )
    updated_at: datetime = Field(
        default_factory=lambda: datetime.now(timezone.utc),
        description="Last update timestamp"
    )


def _in_transaction(kwargs: dict) -> dict:
    """Add the running transaction's session, unless one was passed."""
    if kwargs.get("session") is None:
        session = current_session()
        if session is not None:
            kwargs["session"] = session
    return kwargs


class BaseModel(Document, TimestampMixin):
    """Base model with common fields.

    Reads and writes join the transaction of the @transactional call they run
    in, so a service never has to thread a session through.
    """
    
    model_config = ConfigDict(
        arbitrary_types_allowed=True,
    )

    @classmethod
    def find_one(cls, *args, **kwargs):
        return super().find_one(*args, **_in_transaction(kwargs))

    @classmethod
    def find_many(cls, *args, **kwargs):
        return super().find_many(*args, **_in_transaction(kwargs))

    @classmethod
    def aggregate(cls, *args, **kwargs):
        return super().aggregate(*args, **_in_transaction(kwargs))

    @classmethod
    async def insert_many(cls, *args, **kwargs):
        return await super().insert_many(*args, **_in_transaction(kwargs))

    async def insert(self, **kwargs):
        return await super().insert(**_in_transaction(kwargs))

    async def replace(self, *args, **kwargs):
        return await super().replace(*args, **_in_transaction(kwargs))

    async def save(self, *args, **kwargs):
        return await super().save(*args, **_in_transaction(kwargs))

    async def update(self, *args, **kwargs):
        return await super().update(*args, **_in_transaction(kwargs))

    async def delete(self, *args, **kwargs):
        return await super().delete(*args, **_in_transaction(kwargs))
    
    @model_validator(mode='before')
    @classmethod
    def convert_decimal128(cls, data: Any) -> Any:
        """Convert MongoDB Decimal128 to Python Decimal."""
        try:
            from bson.decimal128 import Decimal128
        except ImportError:
            # If bson is not available, return data as-is
            return data
        
        if isinstance(data, dict):
            converted = {}
            for key, value in data.items():
                if isinstance(value, Decimal128):
                    converted[key] = Decimal(str(value))
                elif isinstance(value, dict):
                    converted[key] = cls.convert_decimal128(value)
                elif isinstance(value, list):
                    converted[key] = [
                        cls.convert_decimal128(item) if isinstance(item, (dict, Decimal128)) else (
                            Decimal(str(item)) if isinstance(item, Decimal128) else item
                        )
                        for item in value
                    ]
                else:
                    converted[key] = value
            return converted
        elif isinstance(data, Decimal128):
            return Decimal(str(data))
        return data
    
    class Settings:
        """Beanie document settings."""
        use_cache = True
        cache_expiration_time = 3600
        validate_on_save = True


class SyncTracked:
    """Mix into a model whose changes other devices pull through /sync/pull.

    Each write leaves a row in the change log naming the entity; the pull
    sends the entity as it is at that moment, so the log holds no copy of
    the data. A model whose rows belong to another entity (a customer's
    balance) names that entity in sync_target and reports every change to it
    as an update.
    """

    sync_entity: ClassVar[str]
    sync_as_update: ClassVar[bool] = False

    def sync_target(self):
        return self.id

    async def _log_sync(self, action: str) -> None:
        from app.models.sync import SyncAction, SyncChangeLog

        await SyncChangeLog(
            business_id=self.business_id,
            entity_type=self.sync_entity,
            entity_id=self.sync_target(),
            action=SyncAction.UPDATE if self.sync_as_update else SyncAction(action),
            sync_timestamp=datetime.now(timezone.utc),
        ).insert()

    @after_event(Insert)
    async def _sync_created(self) -> None:
        await self._log_sync("create")

    @after_event(Replace, Save, SaveChanges, Update)
    async def _sync_updated(self) -> None:
        await self._log_sync("update")

    @after_event(Delete)
    async def _sync_deleted(self) -> None:
        await self._log_sync("delete")
