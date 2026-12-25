"""Business endpoints."""
from typing import List
from fastapi import APIRouter, Depends, HTTPException
from beanie import PydanticObjectId
from beanie.operators import In

from app.api.dependencies import (
    get_current_user,
    get_current_business,
    get_current_membership,
)
from app.core.exceptions import NotFoundError
from app.models.user import User, UserMembership
from app.models.business import Business
from app.schemas.business import BusinessCreate, BusinessUpdate, BusinessResponse
from app.services.business import business_service
from app.services.rbac import rbac_service

router = APIRouter(prefix="/businesses", tags=["Businesses"])


def _business_response(business: Business, access: dict) -> BusinessResponse:
    """The API shape of ``business`` as the member with ``access`` sees it."""
    return BusinessResponse(
        id=str(business.id),
        name=business.name,
        phone=business.phone,
        owner_name=business.owner_name,
        email=business.get_email(),
        address=business.address,
        area=business.area,
        city=business.city,
        business_category=business.business_category,
        is_active=business.is_active,
        language_preference=business.language_preference,
        max_devices=business.max_devices,
        business_type=business.business_type,
        custom_business_type=business.custom_business_type,
        timezone=business.timezone,
        legacy_role=access.get("legacy_role"),
        role_id=access.get("role_id"),
        role_name=access.get("role_name"),
        permissions=access.get("permissions"),
    )


def _require_selected(business_id: str, current_business: Business) -> None:
    """The path must name the business the request selected.

    Otherwise a request for one shop would read or change another.
    """
    if business_id != str(current_business.id):
        raise NotFoundError("Business not found")


@router.post("", response_model=BusinessResponse, status_code=201)
async def create_business(
    data: BusinessCreate,
    current_user: User = Depends(get_current_user),
):
    """Create a new business."""
    business = await business_service.create_business(
        name=data.name,
        phone=data.phone,
        user_id=str(current_user.id),
        owner_name=data.owner_name,
        email=data.email,
        address=data.address,
        area=data.area,
        city=data.city,
        business_category=data.business_category,
        language_preference=data.language_preference,
        max_devices=data.max_devices,
        business_type=data.business_type,
        custom_business_type=data.custom_business_type,
        timezone=data.timezone,
    )
    return _business_response(
        business, {"legacy_role": "owner", "permissions": {"*": "manage"}}
    )


@router.get("", response_model=List[BusinessResponse])
async def list_businesses(
    current_user: User = Depends(get_current_user),
):
    """List all businesses for current user."""
    memberships = await UserMembership.find(
        UserMembership.user_id == current_user.id,
        UserMembership.is_active == True,
    ).to_list()
    if not memberships:
        return []

    business_ids = [membership.business_id for membership in memberships]
    businesses = await Business.find(
        In(Business.id, business_ids),
        Business.is_active == True,
    ).to_list()
    business_map = {business.id: business for business in businesses}

    responses: List[BusinessResponse] = []
    for membership in memberships:
        business = business_map.get(membership.business_id)
        if not business:
            continue
        access_payload = await rbac_service.build_business_access_payload(membership)
        responses.append(_business_response(business, access_payload))
    return responses


@router.get("/{business_id}", response_model=BusinessResponse)
async def get_business(
    business_id: str,
    current_business: Business = Depends(get_current_business),
    membership: UserMembership = Depends(get_current_membership),
):
    """Get business details."""
    _require_selected(business_id, current_business)
    access_payload = await rbac_service.build_business_access_payload(membership)
    return _business_response(current_business, access_payload)


@router.patch("/{business_id}", response_model=BusinessResponse)
async def update_business(
    business_id: str,
    data: BusinessUpdate,
    current_business: Business = Depends(get_current_business),
    membership: UserMembership = Depends(get_current_membership),
):
    """Update business."""
    _require_selected(business_id, current_business)
    access_payload = await rbac_service.build_business_access_payload(membership)
    business = await business_service.update_business(
        business_id=str(current_business.id),
        name=data.name,
        owner_name=data.owner_name,
        email=data.email,
        address=data.address,
        area=data.area,
        city=data.city,
        business_category=data.business_category,
        language_preference=data.language_preference,
        max_devices=data.max_devices,
        timezone=data.timezone,
    )
    return _business_response(business, access_payload)


@router.post("/{business_id}/set-default", response_model=dict)
async def set_default_business(
    business_id: str,
    current_user: User = Depends(get_current_user),
):
    """Set the default business for the current user."""
    try:
        business_obj_id = PydanticObjectId(business_id)
    except (ValueError, TypeError):
        raise HTTPException(status_code=400, detail="Invalid business ID format")

    membership = await UserMembership.find_one(
        UserMembership.user_id == current_user.id,
        UserMembership.business_id == business_obj_id,
        UserMembership.is_active == True,
    )
    if not membership:
        raise HTTPException(status_code=403, detail="You do not have access to this business")

    current_user.default_business_id = business_obj_id
    await current_user.save()

    return {"default_business_id": str(current_user.default_business_id)}
