"""A cash sale may be to a walk-in customer; a credit sale needs a customer."""
import pytest

from app.models.invoice import Invoice, InvoiceItem
from app.models.cash import CashTransaction


@pytest.mark.asyncio
async def test_cash_invoice_without_customer_is_accepted(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    body = {
        "invoice_type": "cash",
        "date": "2026-12-26",
        "items": [{"item_name": "Tea", "quantity": "2", "unit_price": "50"}],
    }
    try:
        response = await client.post("/api/v1/invoices", json=body, headers=headers)
        assert response.status_code == 201, response.text
        assert response.json()["customer_id"] is None
        assert response.json()["total_amount"] in ("100.00", "100", 100)

        body["invoice_type"] = "credit"
        response = await client.post("/api/v1/invoices", json=body, headers=headers)
        assert response.status_code in (400, 422)
    finally:
        invoices = await Invoice.find(Invoice.business_id == test_business.id).to_list()
        for invoice in invoices:
            await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
            await invoice.delete()
        await CashTransaction.find(CashTransaction.business_id == test_business.id).delete()
