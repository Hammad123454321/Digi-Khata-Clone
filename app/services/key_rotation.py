"""Encryption key status for the admin console."""
from app.core.config import get_settings
from app.core.secrets import PUBLISHED_ENCRYPTION_KEYS, SecretsValidator

settings = get_settings()


class KeyRotationService:
    """Reports on the data encryption key.

    Rotating the key in place is not offered: stored data has no
    re-encryption step yet, so a swap would make it unreadable.
    """

    @staticmethod
    async def get_rotation_status() -> dict:
        return {
            "encryption_enabled": settings.ENCRYPTION_ENABLED,
            "key_configured": bool(settings.ENCRYPTION_KEY),
            "key_valid": SecretsValidator.validate_encryption_key(),
            "key_is_public_example": settings.ENCRYPTION_KEY in PUBLISHED_ENCRYPTION_KEYS,
            "rotation_interval_days": settings.KEY_ROTATION_INTERVAL_DAYS,
            "in_place_rotation_available": False,
        }


key_rotation_service = KeyRotationService()
