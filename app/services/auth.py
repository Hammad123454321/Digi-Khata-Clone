"""Authentication service."""
import hmac
import json
import uuid
from datetime import datetime, timezone
from typing import Optional, Dict, Any

from app.core.security import (
    generate_otp,
    create_access_token,
    create_refresh_token,
    verify_token,
    verify_password,
    get_password_hash,
)
from app.core.config import get_settings
from app.core.redis_client import get_redis
from app.core.exceptions import (
    AuthenticationError,
    BusinessLogicError,
    NotFoundError,
    RateLimitError,
)
from app.core.translations import translate
from app.models.user import User, UserMembership
from app.models.business import Business
from app.models.admin import RevokedEmail
from app.services.email import email_service
from app.services.rbac import rbac_service
from app.core.logging import get_logger

settings = get_settings()
logger = get_logger(__name__)


class AuthService:
    """Authentication service."""

    @staticmethod
    def _legacy_refresh_key(user_id: str) -> str:
        return f"refresh_token:{user_id}"

    @staticmethod
    def _session_key(user_id: str, sid: str) -> str:
        return f"refresh_session:{user_id}:{sid}"

    @staticmethod
    def _build_session_payload(
        refresh_token: str,
        device_id: Optional[str],
    ) -> str:
        return json.dumps(
            {
                "refresh_token": refresh_token,
                "device_id": device_id,
                "created_at": datetime.now(timezone.utc).isoformat(),
            }
        )

    @staticmethod
    def _parse_session_payload(raw_payload: Optional[str]) -> Dict[str, Any]:
        if not raw_payload:
            return {}
        try:
            parsed = json.loads(raw_payload)
            if isinstance(parsed, dict):
                return parsed
        except (TypeError, ValueError):
            # Backward compatibility in case a plain token string was stored.
            return {"refresh_token": raw_payload}
        return {}

    @staticmethod
    async def _get_active_user(user_id: str) -> Optional[User]:
        user: Optional[User] = None
        try:
            from beanie import PydanticObjectId

            user = await User.get(PydanticObjectId(user_id))
        except (ValueError, TypeError):
            user = None

        if user is None:
            try:
                user = await User.find_one(
                    User.id == int(user_id), User.is_active == True
                )
            except (ValueError, TypeError):
                user = None

        if not user or not user.is_active:
            return None

        return user

    @staticmethod
    async def _raise_if_otp_locked(redis, email: str, language: str) -> None:
        ttl = await redis.ttl(f"otp_lock:{email}")
        if ttl and ttl > 0:
            raise RateLimitError(
                translate("otp_locked", language, minutes=max(1, -(-ttl // 60))),
                details={"retry_after": ttl},
            )

    @staticmethod
    async def _record_otp_failure(redis, email: str, language: str) -> None:
        """Count a wrong code; too many cancel the code and lock the email."""
        fail_key = f"otp_fail:{email}"
        failures = await redis.incr(fail_key)
        if failures == 1:
            await redis.expire(fail_key, settings.OTP_EXPIRE_MINUTES * 60)
        if failures >= settings.OTP_VERIFY_MAX_FAILURES:
            lockout = settings.OTP_LOCKOUT_MINUTES * 60
            await redis.delete(f"otp:{email}", fail_key)
            await redis.setex(f"otp_lock:{email}", lockout, "1")
            logger.warning("otp_locked", email=email)
            raise RateLimitError(
                translate("otp_locked", language, minutes=settings.OTP_LOCKOUT_MINUTES),
                details={"retry_after": lockout},
            )

    @staticmethod
    async def request_otp(email: str, language: str = "en") -> Dict[str, Any]:
        """Request OTP for email address."""
        email = email.strip().lower()

        # Check if email is revoked/blacklisted
        revoked = await RevokedEmail.find_one(RevokedEmail.email == email)
        if revoked:
            logger.warning("revoked_email_otp_attempt", email=email, reason=revoked.reason)
            raise AuthenticationError("This email address has been suspended and is not authorized to access this platform.")

        # Check if existing user is deactivated
        existing_user = await User.find_one(User.email == email)
        if existing_user and not existing_user.is_active:
            logger.warning("inactive_user_otp_attempt", email=email, user_id=str(existing_user.id))
            raise AuthenticationError("This account has been deactivated. Please contact support.")

        redis = await get_redis()
        await AuthService._raise_if_otp_locked(redis, email, language)

        # At most OTP_MAX_ATTEMPTS codes per email per hour.
        rate_limit_key = f"otp_rate_limit:{email}"
        attempts = await redis.get(rate_limit_key)
        if attempts and int(attempts) >= settings.OTP_MAX_ATTEMPTS:
            ttl = await redis.ttl(rate_limit_key)
            raise RateLimitError(
                translate("max_otp_attempts", language, minutes=max(1, -(-ttl // 60))),
                details={"retry_after": max(ttl, 1)},
            )

        otp = generate_otp()
        otp_key = f"otp:{email}"
        await redis.setex(otp_key, settings.OTP_EXPIRE_MINUTES * 60, otp)
        await email_service.send_otp(email, otp)

        if await redis.incr(rate_limit_key) == 1:
            await redis.expire(rate_limit_key, 3600)
        # A new code starts a fresh count of wrong entries.
        await redis.delete(f"otp_fail:{email}")

        logger.info("otp_requested", email=email)

        return {
            "message": translate("otp_sent_successfully", language) if language != "en" else "OTP sent successfully",
            "expires_in_minutes": settings.OTP_EXPIRE_MINUTES
        }

    @staticmethod
    async def verify_otp(email: str, otp: str, device_id: Optional[str], device_name: Optional[str], language: str = "en") -> Dict[str, Any]:
        """Verify OTP and return tokens."""
        email = email.strip().lower()
        normalized_device_id = (
            device_id.strip() if device_id and device_id.strip() else None
        )

        # Check if email is revoked/blacklisted
        if await RevokedEmail.find_one(RevokedEmail.email == email):
            raise AuthenticationError("This email address has been suspended and is not authorized to access this platform.")

        # Verify OTP from Redis
        redis = await get_redis()
        await AuthService._raise_if_otp_locked(redis, email, language)
        otp_key = f"otp:{email}"
        stored_otp = await redis.get(otp_key)

        if not stored_otp or not hmac.compare_digest(str(stored_otp).encode(), str(otp).encode()):
            await AuthService._record_otp_failure(redis, email, language)
            raise AuthenticationError("Invalid or expired OTP")

        await redis.delete(otp_key, f"otp_fail:{email}")

        # Get or create user
        user = await User.find_one(User.email == email)

        if user and not user.is_active:
            raise AuthenticationError("This account has been deactivated. Please contact support.")

        if not user:
            # Create new user
            user = User(email=email, is_active=True)
            await user.insert()
            logger.info("user_created", user_id=str(user.id), email=email)

        # Update last login
        user.last_login_at = datetime.now(timezone.utc)
        await rbac_service.activate_pending_invites_for_user(user)
        await user.save()

        # Get user's businesses
        memberships = await UserMembership.find(
            UserMembership.user_id == user.id,
            UserMembership.is_active == True,
        ).to_list()

        # Load businesses for memberships
        businesses = []
        for membership in memberships:
            business = await Business.get(membership.business_id)
            if business:
                businesses.append(business)

        # Create tokens - use string id for ObjectId compatibility.
        sid = uuid.uuid4().hex
        token_payload: Dict[str, Any] = {
            "sub": str(user.id),
            "email": user.email,
            "sid": sid,
        }
        if normalized_device_id:
            token_payload["device_id"] = normalized_device_id

        access_token = create_access_token(data=token_payload)
        refresh_token = create_refresh_token(data=token_payload)

        # Store refresh session in Redis (device-scoped).
        session_key = AuthService._session_key(str(user.id), sid)
        await redis.setex(
            session_key,
            settings.REFRESH_TOKEN_EXPIRE_DAYS * 24 * 60 * 60,
            AuthService._build_session_payload(refresh_token, normalized_device_id),
        )

        # Register the device with every business the user belongs to, so sync
        # and device management work in each of them (not only the first).
        # Users without a business yet get it registered on their first sync.
        device_info = None
        if normalized_device_id and businesses:
            from app.services.device import device_service

            for business in businesses:
                await device_service.register_device(
                    business_id=business.id,
                    user_id=user.id,
                    device_id=normalized_device_id,
                    device_name=device_name,
                )
            device_info = {
                "device_id": normalized_device_id,
                "business_id": str(businesses[0].id),
            }

        logger.info("user_authenticated", user_id=str(user.id), email=email)

        membership_by_business_id = {
            str(membership.business_id): membership for membership in memberships
        }
        business_payloads = []
        for business in businesses:
            membership = membership_by_business_id.get(str(business.id))
            access_payload = (
                await rbac_service.build_business_access_payload(membership)
                if membership is not None
                else {}
            )
            business_payloads.append(
                {
                    "id": str(business.id),
                    "name": business.name,
                    "role": membership.role.value if membership else "staff",
                    **access_payload,
                }
            )

        return {
            "access_token": access_token,
            "refresh_token": refresh_token,
            "token_type": "bearer",
            "user": {
                "id": str(user.id),
                "email": user.email,
                "name": user.name,
                "phone": user.phone,
                "language_preference": user.language_preference,
                "default_business_id": str(user.default_business_id) if user.default_business_id else None,
            },
            "businesses": business_payloads,
            "device": device_info,
            "language_preference": user.language_preference,
            "default_business_id": str(user.default_business_id) if user.default_business_id else None,
        }

    @staticmethod
    async def refresh_access_token(
        refresh_token: str, device_id: Optional[str] = None
    ) -> Dict[str, Any]:
        """Refresh access token using refresh token."""
        payload = verify_token(refresh_token, token_type="refresh")
        if not payload:
            raise AuthenticationError("Invalid or expired refresh token")

        user_id = payload.get("sub")
        sid = payload.get("sid")
        token_device_id = payload.get("device_id")
        normalized_device_id = (
            device_id.strip() if device_id and device_id.strip() else None
        )
        if not user_id:
            raise AuthenticationError("Invalid token payload")

        # Verify refresh token in Redis
        redis = await get_redis()
        effective_device_id = normalized_device_id or token_device_id

        if sid:
            # Device-scoped session validation.
            session_key = AuthService._session_key(user_id, sid)
            session_payload = AuthService._parse_session_payload(
                await redis.get(session_key)
            )
            stored_token = session_payload.get("refresh_token")
            session_device_id = session_payload.get("device_id") or token_device_id
            if (
                session_device_id
                and normalized_device_id
                and session_device_id != normalized_device_id
            ):
                raise AuthenticationError("Invalid refresh token")
            if session_device_id:
                effective_device_id = session_device_id
        else:
            # Legacy fallback (pre-session-scoped refresh tokens).
            refresh_key = AuthService._legacy_refresh_key(user_id)
            stored_token = await redis.get(refresh_key)

        if not stored_token or stored_token != refresh_token:
            raise AuthenticationError("Invalid refresh token")

        user = await AuthService._get_active_user(user_id)
        if not user or not user.is_active:
            raise AuthenticationError("User not found or inactive")

        # Create new access token
        access_payload: Dict[str, Any] = {
            "sub": str(user.id),
            "email": user.email,
        }
        if sid:
            access_payload["sid"] = sid
        if effective_device_id:
            access_payload["device_id"] = effective_device_id

        access_token = create_access_token(data=access_payload)

        return {
            "access_token": access_token,
            "token_type": "bearer",
        }

    @staticmethod
    async def logout(
        user_id: str,
        refresh_token: str,
        device_id: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Revoke current refresh session/device."""
        payload = verify_token(refresh_token, token_type="refresh")
        if not payload:
            # Idempotent success to keep client logout deterministic.
            return {"message": "Logged out successfully"}

        token_user_id = payload.get("sub")
        sid = payload.get("sid")
        token_device_id = payload.get("device_id")
        normalized_device_id = (
            device_id.strip() if device_id and device_id.strip() else None
        )

        if not token_user_id or token_user_id != user_id:
            raise AuthenticationError("Invalid refresh token")

        redis = await get_redis()

        if sid:
            session_key = AuthService._session_key(user_id, sid)
            session_payload = AuthService._parse_session_payload(
                await redis.get(session_key)
            )
            session_device_id = session_payload.get("device_id") or token_device_id
            if (
                session_device_id
                and normalized_device_id
                and session_device_id != normalized_device_id
            ):
                raise AuthenticationError("Invalid refresh token")
            await redis.delete(session_key)
            if session_device_id:
                await AuthService._deactivate_device(user_id, session_device_id)
        else:
            # Legacy fallback: old refresh storage was user-scoped.
            refresh_key = AuthService._legacy_refresh_key(user_id)
            stored_token = await redis.get(refresh_key)
            if stored_token and stored_token == refresh_token:
                await redis.delete(refresh_key)

        logger.info("user_logged_out", user_id=user_id, sid=sid)
        return {"message": "Logged out successfully"}

    @staticmethod
    async def _deactivate_device(user_id: str, device_id: str) -> None:
        """A signed-out device no longer counts as active in any business.

        Signing in again reactivates it.
        """
        from beanie import PydanticObjectId
        from app.models.device import Device

        try:
            user_obj_id = PydanticObjectId(user_id)
        except (ValueError, TypeError):
            return
        await Device.find(
            Device.user_id == user_obj_id,
            Device.device_id == device_id,
        ).update({"$set": {"is_active": False}})

    @staticmethod
    async def set_pin(user_id: str, pin: str) -> Dict[str, Any]:
        """Set PIN for user."""
        try:
            from beanie import PydanticObjectId
            user = await User.get(PydanticObjectId(user_id))
        except (ValueError, TypeError):
            user = await User.find_one(User.id == int(user_id))

        if not user:
            raise NotFoundError("User not found")

        user.pin_hash = get_password_hash(pin)
        await user.save()
        redis = await get_redis()
        await redis.delete(f"pin_fail:{user.id}", f"pin_lock:{user.id}")

        logger.info("pin_set", user_id=user_id)

        return {"message": "PIN set successfully"}

    @staticmethod
    async def verify_pin(user_id: str, pin: str, language: str = "en") -> bool:
        """Verify PIN for user."""
        try:
            from beanie import PydanticObjectId
            user = await User.get(PydanticObjectId(user_id))
        except (ValueError, TypeError):
            user = await User.find_one(User.id == int(user_id))

        if not user or not user.pin_hash:
            return False

        redis = await get_redis()
        lock_key = f"pin_lock:{user.id}"
        fail_key = f"pin_fail:{user.id}"
        ttl = await redis.ttl(lock_key)
        if ttl and ttl > 0:
            raise RateLimitError(
                translate("pin_locked", language, minutes=max(1, -(-ttl // 60))),
                details={"retry_after": ttl},
            )
        if verify_password(pin, user.pin_hash):
            await redis.delete(fail_key)
            return True

        failures = await redis.incr(fail_key)
        if failures == 1:
            await redis.expire(fail_key, settings.OTP_LOCKOUT_MINUTES * 60)
        if failures >= settings.OTP_VERIFY_MAX_FAILURES:
            await redis.delete(fail_key)
            await redis.setex(lock_key, settings.OTP_LOCKOUT_MINUTES * 60, "1")
            logger.warning("pin_locked", user_id=str(user.id))
        return False


# Singleton instance
auth_service = AuthService()
