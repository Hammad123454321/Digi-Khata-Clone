"""Tests for Admin Dashboard API, Authentication, Analytics, and Revocation."""
import pytest
from datetime import datetime, timezone
from decimal import Decimal
from httpx import AsyncClient
from beanie import init_beanie
from motor.motor_asyncio import AsyncIOMotorClient

from app.main import app
from app.core.config import get_settings
from app.core.security import get_password_hash
from app.core.database import init_db
from app.models import __all__ as models_list
from app.models.user import User, UserMembership, UserRoleEnum
from app.models.business import Business
from app.models.device import Device
from app.models.customer import Customer
from app.models.invoice import Invoice, InvoiceItem, InvoiceType
from app.models.cash import CashTransaction
from app.models.admin import RevokedEmail, AdminAuditLog
from app.services.admin import admin_service

settings = get_settings()

TEST_ADMIN_PASSWORD = "Test-Admin-Pass-2026"
_TEST_ADMIN_HASH = get_password_hash(TEST_ADMIN_PASSWORD)


@pytest.fixture(autouse=True)
def admin_credentials(monkeypatch):
    """Admin login reads a configured hash; there is no built-in password."""
    monkeypatch.setattr(settings, "ADMIN_PASSWORD_HASH", _TEST_ADMIN_HASH)
    monkeypatch.setattr(settings, "ADMIN_PASSWORD_PLAIN", "")


@pytest.fixture(autouse=True)
async def clean_collections():
    """Clean collections before and after test."""
    await User.delete_all()
    await UserMembership.delete_all()
    await Business.delete_all()
    await Device.delete_all()
    await Customer.delete_all()
    await CashTransaction.delete_all()
    await RevokedEmail.delete_all()
    await AdminAuditLog.delete_all()
    
    yield
    
    await User.delete_all()
    await UserMembership.delete_all()
    await Business.delete_all()
    await Device.delete_all()
    await Customer.delete_all()
    await CashTransaction.delete_all()
    await RevokedEmail.delete_all()
    await AdminAuditLog.delete_all()


@pytest.fixture
async def async_client(client):
    """Use the client fixture from conftest."""
    yield client


@pytest.fixture
async def admin_token():
    """Fixture providing valid admin access token."""
    res = await admin_service.authenticate_admin(
        username=settings.ADMIN_USERNAME,
        password=TEST_ADMIN_PASSWORD,
    )
    return res["access_token"]


# ---------------------------------------------------------------------------
# Admin Authentication Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_admin_login_success(async_client: AsyncClient):
    """Test admin login with valid credentials."""
    response = await async_client.post(
        "/api/v1/admin/auth/login",
        json={"username": "admin", "password": TEST_ADMIN_PASSWORD},
    )
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert data["token_type"] == "bearer"
    assert data["username"] == "admin"
    assert data["role"] == "super_admin"


@pytest.mark.asyncio
async def test_admin_login_invalid_password(async_client: AsyncClient):
    """Test admin login with incorrect password."""
    response = await async_client.post(
        "/api/v1/admin/auth/login",
        json={"username": "admin", "password": "WrongPassword123!"},
    )
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_admin_login_invalid_username(async_client: AsyncClient):
    """Test admin login with unknown username."""
    response = await async_client.post(
        "/api/v1/admin/auth/login",
        json={"username": "unknown_user", "password": TEST_ADMIN_PASSWORD},
    )
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_admin_unauthorized_access(async_client: AsyncClient):
    """Test that accessing admin routes without admin token returns 401."""
    response = await async_client.get("/api/v1/admin/analytics/overview")
    assert response.status_code == 401


# ---------------------------------------------------------------------------
# Analytics & KPI Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_admin_analytics_overview(async_client: AsyncClient, admin_token: str):
    """Test analytics overview returns correct system counts."""
    # Create test owner, staff, and business
    user_owner = User(email="owner@test.com", name="Test Owner", is_active=True)
    await user_owner.insert()

    user_staff = User(email="staff@test.com", name="Test Staff", is_active=True)
    await user_staff.insert()

    biz = Business(name="Super Store", is_active=True, business_category="retail")
    await biz.insert()

    membership = UserMembership(
        user_id=user_owner.id,
        business_id=biz.id,
        role=UserRoleEnum.OWNER,
        is_active=True,
    )
    await membership.insert()

    headers = {"Authorization": f"Bearer {admin_token}"}
    response = await async_client.get("/api/v1/admin/analytics/overview", headers=headers)
    assert response.status_code == 200
    data = response.json()
    summary = data["summary"]
    assert summary["total_users"] >= 2
    assert summary["active_users"] >= 2
    assert summary["total_business_owners"] >= 1
    assert summary["total_businesses"] >= 1


# ---------------------------------------------------------------------------
# User & Business Owner Management Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_list_and_search_users(async_client: AsyncClient, admin_token: str):
    """Test listing users with search query and owner detection."""
    user = User(email="unique_client@company.com", name="Jane Doe", is_active=True)
    await user.insert()

    headers = {"Authorization": f"Bearer {admin_token}"}
    response = await async_client.get("/api/v1/admin/users?search=unique_client", headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["total"] == 1
    assert data["users"][0]["email"] == "unique_client@company.com"


@pytest.mark.asyncio
async def test_toggle_user_active_status(async_client: AsyncClient, admin_token: str):
    """Test deactivating and reactivating a user account."""
    user = User(email="test_toggle@company.com", is_active=True)
    await user.insert()

    headers = {"Authorization": f"Bearer {admin_token}"}
    # Deactivate
    res_deactivate = await async_client.post(
        f"/api/v1/admin/users/{str(user.id)}/toggle-status",
        headers=headers,
        json={"is_active": False},
    )
    assert res_deactivate.status_code == 200
    assert res_deactivate.json()["is_active"] is False

    updated_user = await User.get(user.id)
    assert updated_user.is_active is False

    # Reactivate
    res_activate = await async_client.post(
        f"/api/v1/admin/users/{str(user.id)}/toggle-status",
        headers=headers,
        json={"is_active": True},
    )
    assert res_activate.status_code == 200
    assert res_activate.json()["is_active"] is True


@pytest.mark.asyncio
async def test_delete_user_soft_and_hard(async_client: AsyncClient, admin_token: str):
    """Test soft delete and hard purge of user accounts."""
    user_soft = User(email="user_soft@test.com", is_active=True)
    await user_soft.insert()

    headers = {"Authorization": f"Bearer {admin_token}"}

    # Soft delete (explicit hard_delete=false)
    res_soft = await async_client.delete(f"/api/v1/admin/users/{str(user_soft.id)}?hard_delete=false", headers=headers)
    assert res_soft.status_code == 200
    user_soft_updated = await User.get(user_soft.id)
    assert user_soft_updated.is_active is False
    assert user_soft_updated.deleted_at is not None

    # Hard delete (default hard_delete=true)
    user_hard = User(email="user_hard@test.com", is_active=True)
    await user_hard.insert()
    res_hard = await async_client.delete(f"/api/v1/admin/users/{str(user_hard.id)}", headers=headers)
    assert res_hard.status_code == 200
    user_hard_check = await User.get(user_hard.id)
    assert user_hard_check is None


@pytest.mark.asyncio
async def test_delete_user_cascades_everywhere_from_db(async_client: AsyncClient, admin_token: str):
    """Test that deleting a user purges businesses, devices, customers, ledgers, and transactions everywhere from the DB."""
    # 1. Create User
    owner = User(email="owner_cascade@test.com", name="Owner Cascade", is_active=True)
    await owner.insert()

    # 2. Create Business owned by this user
    biz = Business(name="Owner Store", phone="+923009999999", is_active=True)
    await biz.insert()

    # 3. Create Membership (Owner)
    membership = UserMembership(
        user_id=owner.id,
        business_id=biz.id,
        role=UserRoleEnum.OWNER,
        is_active=True,
    )
    await membership.insert()

    # 4. Create Device for user & business
    device = Device(
        user_id=owner.id,
        business_id=biz.id,
        device_id="device-cascade-999",
        device_name="Owner Phone",
        is_active=True,
    )
    await device.insert()

    # 5. Create Customer for business
    customer = Customer(
        business_id=biz.id,
        name="Customer 1",
        phone="+923001112233",
        is_active=True,
    )
    await customer.insert()

    # 5b. Create Invoice with a line item (InvoiceItem has no business_id)
    invoice = Invoice(
        business_id=biz.id,
        customer_id=customer.id,
        invoice_number="CASCADE-INV-0001",
        invoice_type=InvoiceType.CASH,
        date=datetime.now(timezone.utc),
        subtotal=Decimal("100.00"),
        total_amount=Decimal("100.00"),
    )
    await invoice.insert()
    invoice_item = InvoiceItem(
        invoice_id=invoice.id,
        item_name="Cascade Item",
        quantity=Decimal("1"),
        unit_price=Decimal("100.00"),
        total_price=Decimal("100.00"),
    )
    await invoice_item.insert()

    # 6. Delete user via admin API (hard_delete defaults to true)
    headers = {"Authorization": f"Bearer {admin_token}"}
    res = await async_client.delete(f"/api/v1/admin/users/{str(owner.id)}", headers=headers)
    assert res.status_code == 200
    data = res.json()
    assert data["hard_delete"] is True
    assert data["businesses_purged"] >= 1

    # 7. Verify all records are deleted everywhere from the database
    assert await User.get(owner.id) is None
    assert await Business.get(biz.id) is None
    assert await UserMembership.find(UserMembership.business_id == biz.id).count() == 0
    assert await UserMembership.find(UserMembership.user_id == owner.id).count() == 0
    assert await Device.find(Device.user_id == owner.id).count() == 0
    assert await Device.find(Device.business_id == biz.id).count() == 0
    assert await Customer.find(Customer.business_id == biz.id).count() == 0
    assert await Invoice.find(Invoice.business_id == biz.id).count() == 0
    assert await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).count() == 0


# ---------------------------------------------------------------------------
# Email Blacklist (Revocation) Tests & Auth Pipeline Integration
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_revoke_and_unrevoke_email(async_client: AsyncClient, admin_token: str):
    """Test adding an email to the blacklist, blocking OTP, and restoring access."""
    target_email = "blocked_owner@domain.com"
    headers = {"Authorization": f"Bearer {admin_token}"}

    # 1. Add email to blacklist
    res_revoke = await async_client.post(
        "/api/v1/admin/revoked-emails",
        headers=headers,
        json={"email": target_email, "reason": "Violated terms of service"},
    )
    assert res_revoke.status_code == 201
    assert res_revoke.json()["email"] == target_email

    # 2. Verify OTP request is BLOCKED for revoked email
    res_otp = await async_client.post(
        "/api/v1/auth/request-otp",
        json={"email": target_email},
    )
    assert res_otp.status_code in [400, 401, 403]
    assert "suspended" in res_otp.json().get("detail", "").lower()

    # 3. List revoked emails
    res_list = await async_client.get("/api/v1/admin/revoked-emails", headers=headers)
    assert res_list.status_code == 200
    assert any(item["email"] == target_email for item in res_list.json()["revoked_emails"])

    # 4. Unrevoke/Restore email
    res_unrevoke = await async_client.delete(f"/api/v1/admin/revoked-emails/{target_email}", headers=headers)
    assert res_unrevoke.status_code == 200

    # 5. Verify email is no longer in blacklist
    revoked_doc = await RevokedEmail.find_one(RevokedEmail.email == target_email)
    assert revoked_doc is None


# ---------------------------------------------------------------------------
# Audit Log Tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_audit_logs_recorded(async_client: AsyncClient, admin_token: str):
    """Test that admin operations are recorded in the audit trail."""
    headers = {"Authorization": f"Bearer {admin_token}"}
    response = await async_client.get("/api/v1/admin/audit-logs", headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert "audit_logs" in data
    assert len(data["audit_logs"]) >= 1
    # Check that login or another action was logged
    actions = [log["action"] for log in data["audit_logs"]]
    assert "admin_login" in actions


@pytest.mark.asyncio
async def test_phone_only_user_with_null_email(async_client: AsyncClient, admin_token: str):
    """Ensure users with null email (phone-only) do not crash admin endpoints."""
    phone_user = User(email=None, phone="+923001234567", name="Phone Only", is_active=True)
    await phone_user.insert()

    headers = {"Authorization": f"Bearer {admin_token}"}

    # 1. Overview
    res_overview = await async_client.get("/api/v1/admin/analytics/overview", headers=headers)
    assert res_overview.status_code == 200

    # 2. List users
    res_users = await async_client.get("/api/v1/admin/users", headers=headers)
    assert res_users.status_code == 200
    user_list = res_users.json()["users"]
    found = next((u for u in user_list if u["id"] == str(phone_user.id)), None)
    assert found is not None
    assert "Phone: +923001234567" in found["email"]

    # 3. User details
    res_detail = await async_client.get(f"/api/v1/admin/users/{str(phone_user.id)}", headers=headers)
    assert res_detail.status_code == 200
    assert res_detail.json()["is_revoked"] is False

    # 4. Toggle status
    res_toggle = await async_client.post(
        f"/api/v1/admin/users/{str(phone_user.id)}/toggle-status",
        headers=headers,
        json={"is_active": False},
    )
    assert res_toggle.status_code == 200
    assert res_toggle.json()["is_active"] is False

    # Clean up
    await phone_user.delete()



@pytest.mark.asyncio
async def test_encryption_status_is_admin_only(async_client: AsyncClient, admin_token, auth_headers):
    """Key status lives in the admin console, not in the business API."""
    assert (await async_client.get("/api/v1/key-rotation/status", headers=auth_headers)).status_code == 404
    assert (await async_client.get("/api/v1/admin/system/encryption", headers=auth_headers)).status_code in (401, 403)

    response = await async_client.get(
        "/api/v1/admin/system/encryption",
        headers={"Authorization": f"Bearer {admin_token}"},
    )
    assert response.status_code == 200
    body = response.json()
    assert body["in_place_rotation_available"] is False
    assert set(body) >= {"encryption_enabled", "key_configured", "key_valid", "key_is_public_example"}
