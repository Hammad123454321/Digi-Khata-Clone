"""Payment method (cash or a chosen bank account) and oldest-first settlement."""
from decimal import Decimal

import pytest

from app.models.bank import BankAccount, BankTransaction
from app.models.cash import CashBalance, CashTransaction
from app.models.customer import Customer, CustomerBalance, CustomerTransaction
from app.models.expense import Expense
from app.models.invoice import Invoice, InvoiceItem
from app.models.supplier import Supplier, SupplierBalance, SupplierTransaction


@pytest.fixture
async def biz(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    yield {"headers": headers, "id": test_business.id}
    for model in (
        BankTransaction, BankAccount, CashTransaction, CashBalance, CustomerTransaction,
        CustomerBalance, Customer, Expense, SupplierTransaction, SupplierBalance, Supplier,
    ):
        await model.find(model.business_id == test_business.id).delete()
    for invoice in await Invoice.find(Invoice.business_id == test_business.id).to_list():
        await InvoiceItem.find(InvoiceItem.invoice_id == invoice.id).delete()
        await invoice.delete()
    await Invoice.get_motor_collection().database["counters"].delete_one(
        {"_id": f"invoice:{test_business.id}"}
    )


async def _account(client, biz, opening="1000"):
    response = await client.post(
        "/api/v1/banks/accounts",
        json={"bank_name": "Meezan", "opening_balance": opening},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def _balance(account_id):
    return (await BankAccount.get(account_id)).current_balance


async def _customer(client, biz, name="Ali"):
    response = await client.post("/api/v1/customers", json={"name": name}, headers=biz["headers"])
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def _credit_invoice(client, biz, customer_id, amount, date):
    response = await client.post(
        "/api/v1/invoices",
        json={
            "customer_id": customer_id,
            "invoice_type": "credit",
            "date": date,
            "items": [{"item_name": "Goods", "quantity": "1", "unit_price": amount}],
        },
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def _paid(invoice_id):
    return (await Invoice.get(invoice_id)).paid_amount


@pytest.mark.asyncio
async def test_bank_payment_goes_to_the_chosen_account(client, biz):
    first = await _account(client, biz, "1000")
    second = await _account(client, biz, "1000")
    customer = await _customer(client, biz)

    response = await client.post(
        f"/api/v1/customers/{customer}/payments",
        json={"amount": "300", "date": "2026-12-26T00:00:00Z", "payment_mode": "bank", "bank_account_id": second},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    assert response.json()["payment_mode"] == "bank"
    assert await _balance(first) == Decimal("1000")
    assert await _balance(second) == Decimal("1300")
    assert await CashTransaction.find(CashTransaction.business_id == biz["id"]).count() == 0

    payment_id = response.json()["id"]
    response = await client.patch(
        f"/api/v1/customers/{customer}/payments/{payment_id}",
        json={"amount": "500"},
        headers=biz["headers"],
    )
    assert response.status_code == 200, response.text
    assert await _balance(second) == Decimal("1500")

    response = await client.delete(
        f"/api/v1/customers/{customer}/payments/{payment_id}", headers=biz["headers"]
    )
    assert response.status_code in (200, 204), response.text
    assert await _balance(second) == Decimal("1000")


@pytest.mark.asyncio
async def test_bank_payment_needs_an_account(client, biz):
    customer = await _customer(client, biz)
    response = await client.post(
        f"/api/v1/customers/{customer}/payments",
        json={"amount": "300", "date": "2026-12-26T00:00:00Z", "payment_mode": "bank"},
        headers=biz["headers"],
    )
    assert response.status_code == 422
    assert await CustomerTransaction.find(CustomerTransaction.business_id == biz["id"]).count() == 0


@pytest.mark.asyncio
async def test_expense_salary_and_supplier_payment_use_the_chosen_account(client, biz):
    first = await _account(client, biz, "1000")
    second = await _account(client, biz, "1000")

    response = await client.post(
        "/api/v1/expenses",
        json={"amount": "100", "date": "2026-12-26T00:00:00Z", "payment_mode": "bank", "bank_account_id": second},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    assert response.json()["bank_account_id"] == second

    supplier = await client.post("/api/v1/suppliers", json={"name": "Hamid"}, headers=biz["headers"])
    assert supplier.status_code == 201, supplier.text
    response = await client.post(
        f"/api/v1/suppliers/{supplier.json()['id']}/payments",
        json={"amount": "200", "date": "2026-12-26T00:00:00Z", "payment_mode": "bank", "bank_account_id": second},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text

    assert await _balance(first) == Decimal("1000")
    assert await _balance(second) == Decimal("700")


@pytest.mark.asyncio
async def test_withdrawal_beyond_the_balance_is_refused_without_a_record(client, biz):
    account = await _account(client, biz, "50")
    response = await client.post(
        "/api/v1/expenses",
        json={"amount": "100", "date": "2026-12-26T00:00:00Z", "payment_mode": "bank", "bank_account_id": account},
        headers=biz["headers"],
    )
    assert response.status_code == 400
    assert await Expense.find(Expense.business_id == biz["id"]).count() == 0
    assert await _balance(account) == Decimal("50")


@pytest.mark.asyncio
async def test_general_payment_settles_oldest_invoices_first(client, biz):
    customer = await _customer(client, biz)
    oldest = await _credit_invoice(client, biz, customer, "100", "2026-12-01T00:00:00Z")
    middle = await _credit_invoice(client, biz, customer, "200", "2026-12-10T00:00:00Z")
    newest = await _credit_invoice(client, biz, customer, "300", "2026-12-20T00:00:00Z")

    response = await client.post(
        f"/api/v1/customers/{customer}/payments",
        json={"amount": "250", "date": "2026-12-26T00:00:00Z"},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    payment_id = response.json()["id"]
    assert [await _paid(i) for i in (oldest, middle, newest)] == [Decimal("100"), Decimal("150"), Decimal("0")]

    # Overpaying leaves an advance that settles the next invoice.
    response = await client.patch(
        f"/api/v1/customers/{customer}/payments/{payment_id}",
        json={"amount": "700"},
        headers=biz["headers"],
    )
    assert response.status_code == 200, response.text
    assert [await _paid(i) for i in (oldest, middle, newest)] == [Decimal("100"), Decimal("200"), Decimal("300")]
    balance = await CustomerBalance.find_one(CustomerBalance.business_id == biz["id"])
    assert balance.balance == Decimal("-100")

    later = await _credit_invoice(client, biz, customer, "150", "2026-12-27T00:00:00Z")
    assert await _paid(later) == Decimal("100")

    # Deleting the payment unsettles everything again.
    response = await client.delete(
        f"/api/v1/customers/{customer}/payments/{payment_id}", headers=biz["headers"]
    )
    assert response.status_code in (200, 204)
    assert [await _paid(i) for i in (oldest, middle, newest, later)] == [Decimal("0")] * 4


@pytest.mark.asyncio
async def test_payment_against_an_invoice_stays_on_that_invoice(client, biz):
    customer = await _customer(client, biz)
    oldest = await _credit_invoice(client, biz, customer, "100", "2026-12-01T00:00:00Z")
    newest = await _credit_invoice(client, biz, customer, "300", "2026-12-20T00:00:00Z")

    response = await client.post(
        f"/api/v1/customers/{customer}/payments",
        json={"amount": "300", "date": "2026-12-26T00:00:00Z", "invoice_id": newest},
        headers=biz["headers"],
    )
    assert response.status_code == 201, response.text
    assert await _paid(oldest) == Decimal("0")
    assert await _paid(newest) == Decimal("300")
