"""Invoice responses carry the customer's name so lists can show who bought."""
import pytest

from app.models.cash import CashBalance, CashTransaction
from app.models.customer import Customer, CustomerBalance, CustomerTransaction
from app.models.invoice import Invoice, InvoiceItem


@pytest.fixture
async def biz(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    yield headers
    for model in (
        CashTransaction, CashBalance, CustomerTransaction, CustomerBalance, Customer,
    ):
        await model.find(model.business_id == test_business.id).delete()
    for invoice in await Invoice.find(Invoice.business_id == test_business.id).to_list():
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
        await invoice.delete()
    await Invoice.get_motor_collection().database["counters"].delete_one(
        {"_id": f"invoice:{test_business.id}"}
    )


def _invoice(invoice_type, customer_id=None):
    body = {
        "invoice_type": invoice_type,
        "date": "2026-12-26",
        "items": [{"item_name": "Tea", "quantity": "1", "unit_price": "100"}],
    }
    if customer_id:
        body["customer_id"] = customer_id
    return body


@pytest.mark.asyncio
async def test_list_and_detail_include_customer_name(client, biz):
    response = await client.post(
        "/api/v1/customers", json={"name": "Bilal Ahmed"}, headers=biz
    )
    assert response.status_code == 201, response.text
    customer_id = response.json()["id"]

    response = await client.post(
        "/api/v1/invoices", json=_invoice("credit", customer_id), headers=biz
    )
    assert response.status_code == 201, response.text
    assert response.json()["customer_name"] == "Bilal Ahmed"
    credit_id = response.json()["id"]

    response = await client.post("/api/v1/invoices", json=_invoice("cash"), headers=biz)
    assert response.status_code == 201, response.text
    assert response.json()["customer_name"] is None

    response = await client.get("/api/v1/invoices", headers=biz)
    assert response.status_code == 200, response.text
    names = {row["id"]: row["customer_name"] for row in response.json()}
    assert names[credit_id] == "Bilal Ahmed"
    assert sorted(names.values(), key=str) == ["Bilal Ahmed", None]

    response = await client.get(f"/api/v1/invoices/{credit_id}", headers=biz)
    assert response.status_code == 200, response.text
    assert response.json()["customer_name"] == "Bilal Ahmed"

    response = await client.patch(
        f"/api/v1/invoices/{credit_id}", json={"remarks": "Paid later"}, headers=biz
    )
    assert response.status_code == 200, response.text
    assert response.json()["customer_name"] == "Bilal Ahmed"
