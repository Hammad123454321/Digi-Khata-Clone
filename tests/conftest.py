"""Pytest configuration and fixtures for MongoDB / Beanie."""
import pytest
from typing import AsyncGenerator
from httpx import AsyncClient, ASGITransport
from beanie import init_beanie
from motor.motor_asyncio import AsyncIOMotorClient

from app.main import app
from app.core.config import get_settings
from app.models import __all__ as models_list
from app.models.user import User, UserMembership, UserRoleEnum
from app.models.business import Business
from app.core.security import create_access_token
from app.core.redis_client import close_redis, get_redis
from app.core.transactions import configure_transactions
from app.core.migrations import (
    backfill_phone_hashes,
    prepare_business_owner_phone,
    prepare_device_indexes,
    prepare_invoice_indexes,
)

settings = get_settings()


@pytest.fixture(scope="session")
def anyio_backend():
    return "asyncio"


@pytest.fixture(autouse=True)
async def init_test_database():
    """Initialize test database with Beanie."""
    mongo_url = settings.MONGODB_URL or "mongodb://localhost:27017"
    client = AsyncIOMotorClient(mongo_url, serverSelectionTimeoutMS=3000)
    if hasattr(client, "delegate") and hasattr(client.delegate, "append_metadata"):
        client.append_metadata = client.delegate.append_metadata
    database = client["digikhata_test_db"]

    await prepare_device_indexes(database)
    await prepare_invoice_indexes(database)
    await prepare_business_owner_phone(database)
    await backfill_phone_hashes(database)
    await init_beanie(
        database=database,
        document_models=models_list,
    )
    await configure_transactions(database)
    # Per-IP limits would otherwise carry over between tests and runs.
    redis = await get_redis()
    stale = [key async for key in redis.scan_iter("rate_limit:*")]
    if stale:
        await redis.delete(*stale)
    yield
    client.close()
    # The Redis client is a module-level singleton bound to the event loop that
    # created it; each test runs in a fresh loop, so drop it between tests.
    await close_redis()


@pytest.fixture
async def client() -> AsyncGenerator[AsyncClient, None]:
    """Create test HTTP client."""
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac


@pytest.fixture
async def test_user():
    """Create a test user in MongoDB."""
    user = User(
        email="test_fixture_user@example.com",
        name="Test User",
        phone="+923001234567",
        is_active=True,
    )
    await user.insert()
    yield user
    await user.delete()


@pytest.fixture
async def test_business(test_user):
    """Create a test business in MongoDB with owner membership."""
    biz = Business(
        name="Test Fixture Business",
        phone="+923007654321",
        is_active=True,
    )
    await biz.insert()

    membership = UserMembership(
        user_id=test_user.id,
        business_id=biz.id,
        role=UserRoleEnum.OWNER,
        is_active=True,
    )
    await membership.insert()

    yield biz

    await membership.delete()
    await biz.delete()


@pytest.fixture
def auth_headers(test_user):
    """Create JWT auth header for test user."""
    token = create_access_token(data={"sub": str(test_user.id), "email": test_user.email})
    return {"Authorization": f"Bearer {token}"}
