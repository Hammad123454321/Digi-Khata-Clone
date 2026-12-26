"""Profit and loss: revenue net of discount without tax, cost at time of sale, salaries."""
from decimal import Decimal

import pytest

from app.models.cash import CashBalance, CashTransaction
from app.models.expense import Expense, ExpenseCategory
from app.models.invoice import Invoice, InvoiceItem
from app.models.item import InventoryTransaction, Item
from app.models.staff import Staff, StaffSalary

DAY = "2026-12-20T10:00:00Z"
RANGE = {"start_date": "2026-12-01T00:00:00Z", "end_date": "2026-12-31T23:59:59Z"}


@pytest.fixture
async def biz(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    yield {"headers": headers, "id": test_business.id}
    for model in (
        CashTransaction, CashBalance, Expense, ExpenseCategory, StaffSalary, Staff,
        InventoryTransaction, Item,
    ):
        await model.find(model.business_id == test_business.id).delete()
    for invoice in await Invoice.find(Invoice.business_id == test_business.id).to_list():
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
        await invoice.delete()
    await Invoice.get_motor_collection().database["counters"].delete_one(
        {"_id": f"invoice:{test_business.id}"}
    )


async def _post(client, biz, path, body):
    response = await client.post(f"/api/v1{path}", json=body, headers=biz["headers"])
    assert response.status_code == 201, response.text
    return response.json()


async def _profit_loss(client, biz):
    response = await client.get("/api/v1/reports/profit-loss", params=RANGE, headers=biz["headers"])
    assert response.status_code == 200, response.text
    return response.json()


async def _sell_two(client, biz):
    """Item bought at 60, two sold at 100, 20 discount, 10 tax: total 190."""
    item = await _post(
        client, biz, "/stock/items",
        {"name": "Rice", "purchase_price": "60", "sale_price": "100", "opening_stock": "10"},
    )
    invoice = await _post(
        client, biz, "/invoices",
        {
            "invoice_type": "cash",
            "date": DAY,
            "discount_amount": "20",
            "tax_amount": "10",
            "items": [
                {"item_id": item["id"], "item_name": "Rice", "quantity": "2", "unit_price": "100"},
            ],
        },
    )
    return item, invoice


@pytest.mark.asyncio
async def test_statement_lines(client, biz):
    await _sell_two(client, biz)
    category = await _post(client, biz, "/expenses/categories", {"name": "Rent"})
    await _post(
        client, biz, "/expenses",
        {"category_id": category["id"], "amount": "30", "date": DAY, "payment_mode": "cash"},
    )
    staff = await _post(client, biz, "/staff", {"name": "Bilal"})
    await _post(
        client, biz, f"/staff/{staff['id']}/salaries",
        {"staff_id": staff["id"], "amount": "50", "date": DAY, "payment_mode": "cash"},
    )

    report = await _profit_loss(client, biz)

    assert Decimal(report["total_revenue"]) == Decimal("180")  # 200 less 20 discount, no tax
    assert Decimal(report["cost_of_goods"]) == Decimal("120")
    assert Decimal(report["gross_profit"]) == Decimal("60")
    assert Decimal(report["total_expenses"]) == Decimal("30")
    assert Decimal(report["total_salaries"]) == Decimal("50")
    assert Decimal(report["net_profit"]) == Decimal("-20")
    assert Decimal(report["revenue_breakdown"]["tax_collected"]) == Decimal("10")
    assert Decimal(report["revenue_breakdown"]["total_discount"]) == Decimal("20")
    assert Decimal(report["expenses_by_category"]["Rent"]) == Decimal("30")


@pytest.mark.asyncio
async def test_new_purchase_price_does_not_rewrite_past_profit(client, biz):
    item, invoice = await _sell_two(client, biz)
    response = await client.patch(
        f"/api/v1/stock/items/{item['id']}", json={"purchase_price": "90"}, headers=biz["headers"],
    )
    assert response.status_code == 200, response.text

    assert Decimal((await _profit_loss(client, biz))["cost_of_goods"]) == Decimal("120")

    # Editing the invoice keeps the cost the goods were sold at.
    response = await client.patch(
        f"/api/v1/invoices/{invoice['id']}",
        json={
            "items": [
                {"item_id": item["id"], "item_name": "Rice", "quantity": "3", "unit_price": "100"},
            ],
        },
        headers=biz["headers"],
    )
    assert response.status_code == 200, response.text
    assert Decimal((await _profit_loss(client, biz))["cost_of_goods"]) == Decimal("180")


@pytest.mark.asyncio
async def test_sales_before_the_cost_snapshot_use_the_current_price(client, biz):
    _, invoice = await _sell_two(client, biz)
    await InvoiceItem.find(InvoiceItem.invoice_id == invoice["id"]).update({"$unset": {"unit_cost": ""}})

    assert Decimal((await _profit_loss(client, biz))["cost_of_goods"]) == Decimal("120")


async def _stock_report(client, biz):
    response = await client.get("/api/v1/reports/stock", params=RANGE, headers=biz["headers"])
    assert response.status_code == 200, response.text
    return response.json()


@pytest.mark.asyncio
async def test_stock_is_valued_at_cost_with_sale_value_and_margin(client, biz):
    await _sell_two(client, biz)  # 8 left, cost 60, sale price 100

    report = await _stock_report(client, biz)

    assert Decimal(report["total_stock_value"]) == Decimal("480")
    assert Decimal(report["total_stock_sale_value"]) == Decimal("800")
    assert Decimal(report["total_stock_margin"]) == Decimal("320")


@pytest.mark.asyncio
async def test_stock_report_cost_of_goods_uses_the_cost_at_sale(client, biz):
    item, _ = await _sell_two(client, biz)
    response = await client.patch(
        f"/api/v1/stock/items/{item['id']}", json={"purchase_price": "90"}, headers=biz["headers"],
    )
    assert response.status_code == 200, response.text

    summary = (await _stock_report(client, biz))["profit_loss_summary"]

    assert Decimal(summary["cogs"]) == Decimal("120")
