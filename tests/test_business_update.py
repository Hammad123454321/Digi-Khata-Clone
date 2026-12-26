"""Editing business details from Settings."""
import pytest

from app.models.business import Business
from app.models.user import UserMembership, UserRoleEnum


@pytest.fixture
def owner_headers(auth_headers, test_business):
    return {**auth_headers, "X-Business-Id": str(test_business.id)}


@pytest.mark.asyncio
async def test_details_and_timezone_are_saved(client, owner_headers, test_business):
    response = await client.patch(
        f"/api/v1/businesses/{test_business.id}",
        headers=owner_headers,
        json={
            "name": "Ali Traders",
            "email": "shop@example.com",
            "city": "Lahore",
            "timezone": "Asia/Dubai",
        },
    )

    assert response.status_code == 200, response.text
    body = response.json()
    assert body["name"] == "Ali Traders"
    assert body["email"] == "shop@example.com"
    assert body["timezone"] == "Asia/Dubai"


@pytest.mark.asyncio
async def test_unknown_timezone_is_refused(client, owner_headers, test_business):
    response = await client.patch(
        f"/api/v1/businesses/{test_business.id}",
        headers=owner_headers,
        json={"timezone": "Mars/Olympus"},
    )
    assert response.status_code == 422


@pytest.mark.asyncio
async def test_email_can_be_cleared(client, owner_headers, test_business):
    await client.patch(
        f"/api/v1/businesses/{test_business.id}",
        headers=owner_headers,
        json={"email": "shop@example.com"},
    )

    response = await client.patch(
        f"/api/v1/businesses/{test_business.id}",
        headers=owner_headers,
        json={"email": ""},
    )

    assert response.status_code == 200, response.text
    assert response.json()["email"] is None
    assert (await Business.get(test_business.id)).email is None


@pytest.mark.asyncio
async def test_path_must_name_the_selected_business(
    client, owner_headers, test_business, test_user
):
    other = Business(name="Second shop", phone="+923001112223", is_active=True)
    await other.insert()
    membership = UserMembership(
        user_id=test_user.id,
        business_id=other.id,
        role=UserRoleEnum.OWNER,
        is_active=True,
    )
    await membership.insert()
    try:
        response = await client.patch(
            f"/api/v1/businesses/{other.id}",
            headers=owner_headers,  # selects test_business
            json={"name": "Renamed"},
        )

        assert response.status_code == 404
        assert (await Business.get(test_business.id)).name != "Renamed"
        assert (await Business.get(other.id)).name == "Second shop"
    finally:
        await membership.delete()
        await other.delete()
