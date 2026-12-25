"""Customers and suppliers can be found by their full phone number."""
import pytest

from app.core.migrations import backfill_phone_hashes
from app.core.security import encrypt_data
from app.models.customer import Customer, CustomerBalance
from app.models.supplier import Supplier, SupplierBalance


@pytest.fixture
async def biz(client, test_business, auth_headers):
    yield {"headers": {**auth_headers, "X-Business-Id": str(test_business.id)}, "id": test_business.id}
    for model in (Customer, CustomerBalance, Supplier, SupplierBalance):
        await model.find(model.business_id == test_business.id).delete()


async def _names(client, biz, path, search):
    response = await client.get(f"/api/v1/{path}", params={"search": search}, headers=biz["headers"])
    assert response.status_code == 200, response.text
    return [row["name"] for row in response.json()]


@pytest.mark.parametrize("path", ["customers", "suppliers"])
@pytest.mark.asyncio
async def test_full_number_in_any_format_finds_the_contact(client, biz, path):
    for name, phone in (("Ali", "03001234567"), ("Sara", "03007654321")):
        response = await client.post(f"/api/v1/{path}", json={"name": name, "phone": phone}, headers=biz["headers"])
        assert response.status_code == 201, response.text

    assert await _names(client, biz, path, "+92 300 1234567") == ["Ali"]
    assert await _names(client, biz, path, "0300-1234567") == ["Ali"]
    # Part of a number is not enough: phones are encrypted.
    assert await _names(client, biz, path, "1234567") == []
    # Name search still works.
    assert await _names(client, biz, path, "sar") == ["Sara"]


@pytest.mark.asyncio
async def test_contacts_saved_before_search_get_a_hash(client, biz):
    customer = Customer(business_id=biz["id"], name="Old", phone=encrypt_data("03001234567"))
    await customer.insert()

    await backfill_phone_hashes(Customer.get_motor_collection().database)

    assert await _names(client, biz, "customers", "03001234567") == ["Old"]
