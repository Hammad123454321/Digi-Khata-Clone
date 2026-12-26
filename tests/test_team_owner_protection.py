"""A team manager must not be able to change the owner's membership."""
import pytest
from beanie import PydanticObjectId

from app.core.exceptions import ConflictError
from app.models.user import BusinessRole, User, UserMembership, UserRoleEnum
from app.services.rbac import rbac_service


@pytest.mark.asyncio
async def test_owner_membership_cannot_be_deactivated_or_reassigned():
    business_id = PydanticObjectId()
    owner = User(email="owner_protect@example.com", is_active=True)
    await owner.insert()
    owner_membership = UserMembership(
        user_id=owner.id, business_id=business_id, role=UserRoleEnum.OWNER, is_active=True
    )
    await owner_membership.insert()
    role = await rbac_service.create_role(
        business_id=str(business_id),
        name="Cashier",
        permissions={"cash": "edit"},
        created_by_user_id=str(owner.id),
        actor_is_owner=True,
    )

    try:
        with pytest.raises(ConflictError):
            await rbac_service.update_membership_role(
                business_id=str(business_id),
                membership_id=str(owner_membership.id),
                role_id=str(role.id),
                actor_is_owner=False,
                is_active=False,
            )
        with pytest.raises(ConflictError):
            await rbac_service.provision_team_user(
                business_id=str(business_id),
                actor_user_id=str(owner.id),
                name="Owner",
                email=owner.email,
                role_id=str(role.id),
                actor_is_owner=False,
            )
        reloaded = await UserMembership.get(owner_membership.id)
        assert reloaded.is_active is True
        assert reloaded.custom_role_id is None
    finally:
        await UserMembership.find(UserMembership.business_id == business_id).delete()
        await BusinessRole.find(BusinessRole.business_id == business_id).delete()
        await owner.delete()
