"""Business service."""
from typing import Optional
from beanie import PydanticObjectId
from pymongo.errors import DuplicateKeyError

from app.core.exceptions import NotFoundError, ConflictError, ValidationError
from app.models.business import Business, BusinessTypeEnum
from app.models.user import User, UserMembership, UserRoleEnum
from app.core.logging import get_logger
from app.core.timezones import DEFAULT_TIMEZONE
from app.core.transactions import transactional

logger = get_logger(__name__)


class BusinessService:
    """Business management service."""

    @staticmethod
    @transactional
    async def create_business(
        name: str,
        user_id: str,  # ObjectId string
        phone: Optional[str] = None,
        owner_name: Optional[str] = None,
        email: Optional[str] = None,
        address: Optional[str] = None,
        area: Optional[str] = None,
        city: Optional[str] = None,
        business_category: Optional[str] = None,
        language_preference: str = "en",
        max_devices: int = 3,
        business_type: BusinessTypeEnum = BusinessTypeEnum.OTHER,
        custom_business_type: Optional[str] = None,
        timezone: str = DEFAULT_TIMEZONE,
    ) -> Business:
        """Create a new business and add user as owner."""
        try:
            user_obj_id = PydanticObjectId(user_id)
        except (ValueError, TypeError):
            logger.error("invalid_user_id", user_id=user_id)
            raise ValidationError(
                "Invalid user ID format",
                {"user_id": [f"'{user_id}' is not a valid ObjectId"]},
            )

        if phone:
            existing = await Business.find_one(
                Business.owner_user_id == user_obj_id,
                Business.phone == phone,
            )
            if existing:
                raise ConflictError("You already have a business with this phone number")

        business = Business(
            name=name,
            phone=phone,
            owner_user_id=user_obj_id,
            owner_name=owner_name,
            address=address,
            area=area,
            city=city,
            business_category=business_category,
            language_preference=language_preference,
            max_devices=max_devices,
            is_active=True,
            business_type=business_type,
            custom_business_type=custom_business_type,
            timezone=timezone,
        )
        if email:
            business.set_email(email)
        try:
            await business.insert()
        except DuplicateKeyError:
            # Two requests raced past the check above; the unique index won.
            raise ConflictError("You already have a business with this phone number")

        await UserMembership(
            user_id=user_obj_id,
            business_id=business.id,
            role=UserRoleEnum.OWNER,
            is_active=True,
        ).insert()

        # The owner's name belongs to the person: keep it on their user record.
        if owner_name and owner_name.strip():
            user = await User.get(user_obj_id)
            if user and not (user.name or "").strip():
                user.name = owner_name.strip()
                await user.save()

        logger.info("business_created", business_id=str(business.id), user_id=user_id)

        return business

    @staticmethod
    async def get_business(business_id: str) -> Business:
        """Get business by ID."""
        try:
            business = await Business.get(PydanticObjectId(business_id))
        except (ValueError, TypeError):
            raise NotFoundError("Business not found")

        if not business:
            raise NotFoundError("Business not found")

        return business

    @staticmethod
    async def update_business(
        business_id: str,
        name: Optional[str] = None,
        owner_name: Optional[str] = None,
        email: Optional[str] = None,
        address: Optional[str] = None,
        area: Optional[str] = None,
        city: Optional[str] = None,
        business_category: Optional[str] = None,
        language_preference: Optional[str] = None,
        max_devices: Optional[int] = None,
        timezone: Optional[str] = None,
    ) -> Business:
        """Update business."""
        business = await BusinessService.get_business(business_id)

        if name is not None:
            business.name = name
        if owner_name is not None:
            business.owner_name = owner_name
        if email is not None:
            business.set_email(email)
        if address is not None:
            business.address = address
        if area is not None:
            business.area = area
        if city is not None:
            business.city = city
        if business_category is not None:
            business.business_category = business_category
        if language_preference is not None:
            business.language_preference = language_preference
        if max_devices is not None:
            business.max_devices = max_devices
        if timezone is not None:
            business.timezone = timezone

        await business.save()

        logger.info("business_updated", business_id=business_id)

        return business

    @staticmethod
    async def list_user_businesses(user_id: str) -> list[Business]:
        """List all businesses for a user."""
        try:
            user_obj_id = PydanticObjectId(user_id)
        except (ValueError, TypeError):
            raise ValidationError(
                "Invalid user ID format",
                {"user_id": [f"'{user_id}' is not a valid ObjectId"]},
            )

        memberships = await UserMembership.find(
            UserMembership.user_id == user_obj_id,
            UserMembership.is_active == True,
        ).to_list()

        # Get businesses
        businesses = []
        for membership in memberships:
            business = await Business.get(membership.business_id)
            if business:
                businesses.append(business)

        return businesses


# Singleton instance
business_service = BusinessService()
