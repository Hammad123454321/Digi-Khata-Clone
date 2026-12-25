"""A business phone is unique per owner, not across all owners."""
import pytest
from pymongo.errors import DuplicateKeyError

from app.core.migrations import prepare_business_owner_phone
from app.core.security import create_access_token
from app.models.business import Business
from app.models.user import User, UserMembership, UserRoleEnum

PHONE = "+923001112233"


@pytest.fixture
async def other_user():
    user = User(email="other_owner@example.com", name="Other", phone="+923009998877", is_active=True)
    await user.insert()
    yield user
    await user.delete()


@pytest.fixture(autouse=True)
async def cleanup():
    yield
    for business in await Business.find(Business.phone == PHONE).to_list():
        await UserMembership.find(UserMembership.business_id == business.id).delete()
        await business.delete()


def _headers(user):
    return {"Authorization": f"Bearer {create_access_token(data={'sub': str(user.id), 'email': user.email})}"}


async def _create(client, user, name):
    return await client.post(
        "/api/v1/businesses",
        json={"name": name, "phone": PHONE, "business_type": "retail_shop"},
        headers=_headers(user),
    )


@pytest.mark.asyncio
async def test_same_owner_cannot_reuse_a_phone(client, test_user):
    assert (await _create(client, test_user, "Shop A")).status_code == 201
    response = await _create(client, test_user, "Shop B")
    assert response.status_code == 409, response.text


@pytest.mark.asyncio
async def test_different_owners_may_share_a_phone(client, test_user, other_user):
    assert (await _create(client, test_user, "Shop A")).status_code == 201
    assert (await _create(client, other_user, "Shop B")).status_code == 201


@pytest.mark.asyncio
async def test_database_blocks_a_duplicate_that_skips_the_check(test_user):
    await Business(name="A", phone=PHONE, owner_user_id=test_user.id).insert()
    with pytest.raises(DuplicateKeyError):
        await Business(name="B", phone=PHONE, owner_user_id=test_user.id).insert()


@pytest.mark.asyncio
async def test_existing_businesses_get_their_owner(test_user):
    business = Business(name="Old", phone=PHONE)
    await business.insert()
    await UserMembership(user_id=test_user.id, business_id=business.id, role=UserRoleEnum.OWNER).insert()

    await prepare_business_owner_phone(Business.get_motor_collection().database)

    assert (await Business.get(business.id)).owner_user_id == test_user.id


@pytest.mark.asyncio
async def test_business_time_zone_defaults_to_karachi_and_can_change(client, test_user):
    response = await _create(client, test_user, "Shop A")
    assert response.json()["timezone"] == "Asia/Karachi"
    business_id = response.json()["id"]
    headers = {**_headers(test_user), "X-Business-Id": business_id}

    response = await client.patch(f"/api/v1/businesses/{business_id}", json={"timezone": "Asia/Dubai"}, headers=headers)
    assert response.status_code == 200, response.text
    assert response.json()["timezone"] == "Asia/Dubai"

    response = await client.patch(f"/api/v1/businesses/{business_id}", json={"timezone": "Mars/Base"}, headers=headers)
    assert response.status_code == 422


@pytest.mark.asyncio
async def test_owner_name_lands_on_the_user_and_can_be_changed(client, other_user):
    other_user.name = None
    await other_user.save()
    response = await client.post(
        "/api/v1/businesses",
        json={"name": "Shop", "phone": PHONE, "owner_name": "Hamid Khan", "business_type": "retail_shop"},
        headers=_headers(other_user),
    )
    assert response.status_code == 201, response.text
    assert (await User.get(other_user.id)).name == "Hamid Khan"

    response = await client.patch("/api/v1/auth/me/name", json={"name": "Hamid Ali"}, headers=_headers(other_user))
    assert response.status_code == 200, response.text
    assert (await User.get(other_user.id)).name == "Hamid Ali"
    business = await Business.find_one(Business.owner_user_id == other_user.id)
    assert business.owner_name == "Hamid Ali"
