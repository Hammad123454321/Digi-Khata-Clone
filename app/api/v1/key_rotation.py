"""Key rotation API endpoints."""
from fastapi import APIRouter, Depends, HTTPException, status
from typing import Optional

from app.api.dependencies import get_current_user, require_role
from app.models.user import User, UserMembership
from app.services.key_rotation import key_rotation_service
from app.core.logging import get_logger

router = APIRouter(prefix="/key-rotation", tags=["key-rotation"])
logger = get_logger(__name__)


@router.post("/rotate")
async def rotate_key(
    new_key: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    _membership: UserMembership = Depends(require_role("owner")),
):
    """
    Rotate encryption key. Owner-only.

    Rotation currently has no data re-encryption step, so swapping the key in
    place would make all previously-encrypted data undecryptable. Until a proper
    re-encryption migration exists, this endpoint refuses to perform an
    in-place swap rather than silently corrupting every tenant's data.

    Args:
        new_key: Optional new key (base64 encoded).
    """
    raise HTTPException(
        status_code=status.HTTP_409_CONFLICT,
        detail=(
            "Key rotation is disabled: no re-encryption migration is available, "
            "so rotating the key in place would make existing encrypted data "
            "unrecoverable. Run a re-encryption migration before rotating."
        ),
    )


@router.get("/status")
async def get_rotation_status(
    current_user: User = Depends(get_current_user),
    _membership: UserMembership = Depends(require_role("owner")),
):
    """
    Get key rotation status. Owner-only.
    """
    return await key_rotation_service.get_rotation_status()
