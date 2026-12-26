"""The sync change feed: what other devices pull."""
from datetime import timedelta
from decimal import Decimal

import pytest

from app.core.security import create_access_token
from app.models.bank import BankAccount, BankTransaction
from app.models.cash import CashBalance, CashTransaction
from app.models.customer import Customer, CustomerBalance, CustomerTransaction
from app.models.device import Device
from app.models.invoice import Invoice, InvoiceItem
from app.models.staff import Staff
from app.models.sync import SyncChangeLog
from app.models.user import User, UserMembership, UserRoleEnum
from app.services import sync as sync_module


@pytest.fixture(autouse=True)
def no_settle_delay(monkeypatch):
    monkeypatch.setattr(sync_module, "SETTLE_DELAY", timedelta(0), raising=False)


@pytest.fixture
async def biz(client, test_business, auth_headers):
    yield {"headers": {**auth_headers, "X-Business-Id": str(test_business.id)}, "id": test_business.id}
    for model in (
        Customer, CustomerBalance, CustomerTransaction, CashTransaction, CashBalance, Staff,
        BankAccount, BankTransaction, SyncChangeLog, Device,
    ):
        await model.find(model.business_id == test_business.id).delete()
    for invoice in await Invoice.find(Invoice.business_id == test_business.id).to_list():
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
        await invoice.delete()
    await Invoice.get_motor_collection().database["counters"].delete_one(
        {"_id": f"invoice:{test_business.id}"}
    )


@pytest.fixture
async def staff_headers(test_business):
    user = User(email="sync_staff@example.com", name="Staff", phone="+923005550001", is_active=True)
    await user.insert()
    membership = UserMembership(
        user_id=user.id, business_id=test_business.id, role=UserRoleEnum.STAFF, is_active=True
    )
    await membership.insert()
    token = create_access_token(data={"sub": str(user.id), "email": user.email})
    yield {"Authorization": f"Bearer {token}", "X-Business-Id": str(test_business.id)}
    await membership.delete()
    await user.delete()


async def _pull(client, headers, device="device-b", cursor=None):
    response = await client.post(
        "/api/v1/sync/pull",
        json={"cursor": cursor} if cursor else {},
        headers={**headers, "X-Device-Id": device},
    )
    assert response.status_code == 200, response.text
    return response.json()


def _by_type(body, entity_type):
    return [c for c in body["changes"] if c["entity_type"] == entity_type]


@pytest.mark.asyncio
async def test_another_device_gets_new_entries_as_they_are_now(client, biz):
    await _pull(client, biz["headers"])  # register the device and move past older changes
    customer = await client.post(
        "/api/v1/customers", json={"name": "Ali", "phone": "03001234567"}, headers=biz["headers"]
    )
    customer_id = customer.json()["id"]
    await client.post(
        f"/api/v1/customers/{customer_id}/payments",
        json={"amount": "300", "date": "2026-12-20T10:00:00"},
        headers=biz["headers"],
    )

    body = await _pull(client, biz["headers"])

    [customer_change] = _by_type(body, "customer")
    assert customer_change["entity_id"] == customer_id
    assert customer_change["data"]["phone"] == "03001234567"  # decrypted, as REST sends it
    assert "phone_hash" not in customer_change["data"]
    assert Decimal(customer_change["data"]["balance"]) == Decimal("-300")
    [payment] = _by_type(body, "customer_transaction")
    assert Decimal(payment["data"]["amount"]) == Decimal("300")
    assert _by_type(body, "cash_transaction")

    # Nothing is sent twice.
    assert (await _pull(client, biz["headers"], cursor=body["next_cursor"]))["changes"] == []


@pytest.mark.asyncio
async def test_a_deleted_invoice_arrives_as_a_delete(client, biz):
    await _pull(client, biz["headers"])
    invoice = await client.post(
        "/api/v1/invoices",
        json={
            "invoice_type": "cash",
            "date": "2026-12-20T10:00:00",
            "items": [{"item_name": "Tea", "quantity": "1", "unit_price": "50"}],
        },
        headers=biz["headers"],
    )
    invoice_id = invoice.json()["id"]
    created = _by_type(await _pull(client, biz["headers"]), "invoice")
    assert created[0]["data"]["items"][0]["item_name"] == "Tea"

    response = await client.delete(f"/api/v1/invoices/{invoice_id}", headers=biz["headers"])
    assert response.status_code in (200, 204), response.text

    [deleted] = _by_type(await _pull(client, biz["headers"]), "invoice")
    assert deleted["action"] == "delete"
    assert deleted["entity_id"] == invoice_id


@pytest.mark.asyncio
async def test_bank_balance_changes_reach_other_devices(client, biz):
    await _pull(client, biz["headers"])
    account = await client.post(
        "/api/v1/banks/accounts", json={"bank_name": "Meezan", "opening_balance": "1000"}, headers=biz["headers"]
    )
    await _pull(client, biz["headers"])
    response = await client.post(
        "/api/v1/banks/transactions",
        json={
            "bank_account_id": account.json()["id"],
            "transaction_type": "deposit",
            "amount": "250",
            "date": "2026-12-20T10:00:00",
        },
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text

    [change] = _by_type(await _pull(client, biz["headers"]), "bank_account")
    assert Decimal(change["data"]["current_balance"]) == Decimal("1250")


@pytest.mark.asyncio
async def test_staff_can_pull_but_only_what_they_may_view(client, biz, staff_headers):
    await _pull(client, staff_headers, device="staff-phone")
    await client.post("/api/v1/customers", json={"name": "Ali"}, headers=biz["headers"])
    await client.post("/api/v1/staff", json={"name": "Bilal"}, headers=biz["headers"])

    body = await _pull(client, staff_headers, device="staff-phone")

    assert _by_type(body, "customer")
    assert _by_type(body, "staff") == []
