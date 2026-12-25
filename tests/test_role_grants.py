"""Only the business owner may hand out roles that carry manage access."""
import pytest

from app.core.security import create_access_token
from app.models.user import BusinessRole, TeamInvite, User, UserMembership, UserRoleEnum


@pytest.fixture
async def team_admin(test_business):
    """A non-owner member whose custom role lets them manage the team."""
    role = BusinessRole(
        business_id=test_business.id,
        name="Team admin",
        normalized_name="team admin",
        permissions={"team": "manage"},
        is_active=True,
    )
    await role.insert()
    user = User(email="team_admin_grants@example.com", is_active=True)
    await user.insert()
    membership = UserMembership(
        user_id=user.id,
        business_id=test_business.id,
        role=UserRoleEnum.STAFF,
        custom_role_id=role.id,
        is_active=True,
    )
    await membership.insert()
    token = create_access_token(data={"sub": str(user.id), "email": user.email})
    yield {
        "headers": {
            "Authorization": f"Bearer {token}",
            "X-Business-Id": str(test_business.id),
        },
        "role": role,
        "membership": membership,
    }
    await TeamInvite.find(TeamInvite.business_id == test_business.id).delete()
    await UserMembership.find(UserMembership.user_id == user.id).delete()
    await BusinessRole.find(BusinessRole.business_id == test_business.id).delete()
    await user.delete()


@pytest.mark.asyncio
async def test_non_owner_cannot_create_or_assign_manage_roles(client, team_admin):
    headers = team_admin["headers"]

    response = await client.post(
        "/api/v1/roles", json={"name": "Boss", "permissions": {"cash": "manage"}}, headers=headers
    )
    assert response.status_code == 403

    response = await client.post(
        "/api/v1/roles", json={"name": "Cashier", "permissions": {"cash": "edit"}}, headers=headers
    )
    assert response.status_code == 201
    cashier_id = response.json()["id"]

    response = await client.patch(
        f"/api/v1/roles/{cashier_id}",
        json={"permissions": {"cash": "manage"}},
        headers=headers,
    )
    assert response.status_code == 403

    response = await client.post(
        "/api/v1/team/users",
        json={"name": "New", "email": "new_grant@example.com", "role_id": str(team_admin["role"].id)},
        headers=headers,
    )
    assert response.status_code == 403

    response = await client.post(
        "/api/v1/team/users",
        json={"name": "New", "email": "new_grant@example.com", "role_id": cashier_id},
        headers=headers,
    )
    assert response.status_code == 201


@pytest.mark.asyncio
async def test_non_owner_cannot_demote_another_manager(client, team_admin, test_business):
    other = User(email="other_manager_grants@example.com", is_active=True)
    await other.insert()
    other_membership = UserMembership(
        user_id=other.id,
        business_id=test_business.id,
        role=UserRoleEnum.STAFF,
        custom_role_id=team_admin["role"].id,
        is_active=True,
    )
    await other_membership.insert()
    try:
        response = await client.patch(
            f"/api/v1/team/users/{other_membership.id}",
            json={"role_id": str(team_admin["role"].id), "is_active": False},
            headers=team_admin["headers"],
        )
        assert response.status_code == 403
        assert (await UserMembership.get(other_membership.id)).is_active is True
    finally:
        await other_membership.delete()
        await other.delete()


@pytest.mark.asyncio
async def test_owner_can_create_and_assign_manage_roles(client, test_business, auth_headers, team_admin):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id)}
    response = await client.post(
        "/api/v1/roles", json={"name": "Boss", "permissions": {"cash": "manage"}}, headers=headers
    )
    assert response.status_code == 201

    response = await client.post(
        "/api/v1/team/users",
        json={"name": "New", "email": "new_grant@example.com", "role_id": response.json()["id"]},
        headers=headers,
    )
    assert response.status_code == 201
