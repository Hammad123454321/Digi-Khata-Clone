"""Editing, archiving and restoring customers and suppliers."""
import pytest

from app.models.cash import CashBalance, CashTransaction
from app.models.customer import Customer, CustomerBalance, CustomerTransaction
from app.models.supplier import Supplier, SupplierBalance, SupplierTransaction


@pytest.fixture
async def biz(client, test_business, auth_headers):
    yield {"headers": {**auth_headers, "X-Business-Id": str(test_business.id)}, "id": test_business.id}
    for model in (
        Customer, CustomerBalance, CustomerTransaction, Supplier, SupplierBalance,
        SupplierTransaction, CashTransaction, CashBalance,
    ):
        await model.find(model.business_id == test_business.id).delete()


async def _create(client, biz, path, **body):
    response = await client.post(f"/api/v1/{path}", json={"name": "Ali", **body}, headers=biz["headers"])
    assert response.status_code == 201, response.text
    return response.json()["id"]


@pytest.mark.parametrize("path", ["customers", "suppliers"])
@pytest.mark.asyncio
async def test_details_can_be_edited_and_phone_cleared(client, biz, path):
    party_id = await _create(client, biz, path, phone="03001234567")

    response = await client.patch(
        f"/api/v1/{path}/{party_id}", json={"name": "Ali Traders", "address": "Saddar"}, headers=biz["headers"]
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert (body["name"], body["address"], body["phone"]) == ("Ali Traders", "Saddar", "03001234567")

    response = await client.patch(f"/api/v1/{path}/{party_id}", json={"phone": ""}, headers=biz["headers"])
    assert response.json()["phone"] is None
    found = await client.get(f"/api/v1/{path}", params={"search": "03001234567"}, headers=biz["headers"])
    assert found.json() == []


@pytest.mark.parametrize("path", ["customers", "suppliers"])
@pytest.mark.asyncio
async def test_archive_needs_zero_balance_and_can_be_undone(client, biz, path):
    party_id = await _create(client, biz, path)
    response = await client.post(
        f"/api/v1/{path}/{party_id}/payments",
        json={"amount": "100", "date": "2026-12-20T10:00:00", "payment_mode": "cash"},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text

    response = await client.delete(f"/api/v1/{path}/{party_id}", headers=biz["headers"])
    assert response.status_code == 400
    assert "balance" in response.text

    # Bring the balance back to zero, then archive.
    model, balance_model, key = (
        (Customer, CustomerBalance, "customer_id") if path == "customers" else (Supplier, SupplierBalance, "supplier_id")
    )
    row = await balance_model.find_one({key: (await model.get(party_id)).id})
    row.balance = 0
    await row.save()

    assert (await client.delete(f"/api/v1/{path}/{party_id}", headers=biz["headers"])).status_code == 204
    active = await client.get(f"/api/v1/{path}", params={"is_active": True}, headers=biz["headers"])
    assert party_id not in [p["id"] for p in active.json()]

    response = await client.post(f"/api/v1/{path}/{party_id}/restore", headers=biz["headers"])
    assert response.status_code == 200, response.text
    assert response.json()["is_active"] is True
