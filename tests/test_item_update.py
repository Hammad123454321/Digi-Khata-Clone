"""Editing a stock item: who may change its cost, and clearing the threshold."""
import pytest

from app.core.security import create_access_token
from app.models.item import Item
from app.models.user import BusinessRole, User, UserMembership, UserRoleEnum


@pytest.fixture
async def owner(auth_headers, test_business):
    yield {"headers": {**auth_headers, "X-Business-Id": str(test_business.id)}}
    await Item.find(Item.business_id == test_business.id).delete()


@pytest.fixture
async def stock_clerk(test_business):
    """A member who may edit stock but may not see purchase prices."""
    role = BusinessRole(
        business_id=test_business.id,
        name="Stock clerk",
        normalized_name="stock clerk",
        permissions={"stock": "edit"},
        is_active=True,
    )
    await role.insert()
    user = User(email="stock_clerk_items@example.com", is_active=True)
    await user.insert()
    await UserMembership(
        user_id=user.id,
        business_id=test_business.id,
        role=UserRoleEnum.STAFF,
        custom_role_id=role.id,
        is_active=True,
    ).insert()
    token = create_access_token(data={"sub": str(user.id), "email": user.email})
    yield {
        "headers": {
            "Authorization": f"Bearer {token}",
            "X-Business-Id": str(test_business.id),
        }
    }
    await UserMembership.find(UserMembership.user_id == user.id).delete()
    await BusinessRole.find(BusinessRole.business_id == test_business.id).delete()
    await user.delete()


async def _create_item(client, headers, **extra):
    response = await client.post(
        "/api/v1/stock/items",
        json={
            "name": "Rice",
            "purchase_price": "100",
            "sale_price": "130",
            "unit": "kg",
            "opening_stock": "5",
            **extra,
        },
        headers=headers,
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


@pytest.mark.asyncio
async def test_member_who_cannot_see_cost_cannot_change_it(client, owner, stock_clerk):
    item_id = await _create_item(client, owner["headers"])

    response = await client.patch(
        f"/api/v1/stock/items/{item_id}",
        json={"purchase_price": "1"},
        headers=stock_clerk["headers"],
    )

    assert response.status_code == 403
    item = await Item.get(item_id)
    assert float(item.purchase_price) == 100


@pytest.mark.asyncio
async def test_member_who_cannot_see_cost_can_still_edit_other_fields(
    client, owner, stock_clerk
):
    item_id = await _create_item(client, owner["headers"])

    response = await client.patch(
        f"/api/v1/stock/items/{item_id}",
        json={"name": "Basmati rice", "sale_price": "140"},
        headers=stock_clerk["headers"],
    )

    assert response.status_code == 200, response.text
    body = response.json()
    assert body["name"] == "Basmati rice"
    assert body["purchase_price"] == "0.00"  # still masked for them
    assert float((await Item.get(item_id)).purchase_price) == 100


@pytest.mark.asyncio
async def test_owner_can_change_cost(client, owner):
    item_id = await _create_item(client, owner["headers"])

    response = await client.patch(
        f"/api/v1/stock/items/{item_id}",
        json={"purchase_price": "110"},
        headers=owner["headers"],
    )

    assert response.status_code == 200, response.text
    assert float(response.json()["purchase_price"]) == 110


@pytest.mark.asyncio
async def test_low_stock_threshold_can_be_cleared(client, owner):
    item_id = await _create_item(client, owner["headers"], min_stock_threshold="3")

    response = await client.patch(
        f"/api/v1/stock/items/{item_id}",
        json={"min_stock_threshold": None},
        headers=owner["headers"],
    )

    assert response.status_code == 200, response.text
    assert (await Item.get(item_id)).min_stock_threshold is None


@pytest.mark.asyncio
async def test_threshold_left_out_is_kept(client, owner):
    item_id = await _create_item(client, owner["headers"], min_stock_threshold="3")

    response = await client.patch(
        f"/api/v1/stock/items/{item_id}",
        json={"name": "Rice 5kg"},
        headers=owner["headers"],
    )

    assert response.status_code == 200, response.text
    assert float((await Item.get(item_id)).min_stock_threshold) == 3
