"""Multi-document writes are all or nothing."""
from decimal import Decimal
from types import SimpleNamespace

import pytest

from app.core import transactions
from app.models.cash import CashBalance, CashTransaction
from app.models.invoice import Invoice, InvoiceItem
from app.models.item import InventoryTransaction, Item
from app.services.cash import cash_service


@pytest.fixture
async def biz(client, test_business, auth_headers):
    yield {"headers": {**auth_headers, "X-Business-Id": str(test_business.id)}, "id": test_business.id}
    for model in (CashTransaction, CashBalance, InventoryTransaction, Item):
        await model.find(model.business_id == test_business.id).delete()
    for invoice in await Invoice.find(Invoice.business_id == test_business.id).to_list():
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
        await invoice.delete()
    await Invoice.get_motor_collection().database["counters"].delete_one(
        {"_id": f"invoice:{test_business.id}"}
    )


async def _sell(client, biz, item_id):
    return await client.post(
        "/api/v1/invoices",
        json={
            "invoice_type": "cash",
            "date": "2026-12-20T10:00:00Z",
            "items": [{"item_id": item_id, "item_name": "Rice", "quantity": "2", "unit_price": "100"}],
        },
        headers=biz["headers"],
    )


@pytest.mark.asyncio
async def test_a_failure_midway_leaves_nothing_behind(client, biz, monkeypatch):
    response = await client.post(
        "/api/v1/stock/items",
        json={"name": "Rice", "purchase_price": "60", "sale_price": "100", "opening_stock": "10"},
        headers=biz["headers"],
    )
    item_id = response.json()["id"]

    async def broken(*args, **kwargs):
        raise RuntimeError("cash ledger unavailable")

    # The invoice, its line and the stock movement are written before the
    # cash entry fails.
    monkeypatch.setattr(cash_service, "create_transaction", broken)
    with pytest.raises(RuntimeError):
        await _sell(client, biz, item_id)
    monkeypatch.undo()

    assert await Invoice.find(Invoice.business_id == biz["id"]).count() == 0
    assert (await Item.get(item_id)).current_stock == Decimal("10")
    assert await InventoryTransaction.find(
        InventoryTransaction.business_id == biz["id"],
        InventoryTransaction.reference_type == "invoice",
    ).count() == 0

    # The failed sale gave its number back.
    response = await _sell(client, biz, item_id)
    assert response.status_code == 201, response.text
    assert response.json()["invoice_number"] == "INV-000001"


@pytest.mark.asyncio
async def test_standalone_server_runs_without_transactions_and_warns(monkeypatch):
    warnings = []
    monkeypatch.setattr(transactions.logger, "warning", lambda event, **kw: warnings.append(event))

    async def hello(_command):
        return {"isWritablePrimary": True}

    standalone = SimpleNamespace(client=SimpleNamespace(admin=SimpleNamespace(command=hello)))
    previous = transactions._client
    try:
        assert await transactions.configure_transactions(standalone) is False
        assert transactions._client is None
        assert warnings == ["mongodb_transactions_unavailable"]
    finally:
        transactions._client = previous
