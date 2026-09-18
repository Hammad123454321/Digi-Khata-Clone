"""Admin API authentication dependencies."""
from typing import Optional
from fastapi import Header, Request
from app.core.exceptions import AuthenticationError, AuthorizationError
from app.core.security import verify_token
from app.core.config import get_settings

settings = get_settings()


async def get_current_admin(
    request: Request,
    authorization: Optional[str] = Header(None),
) -> dict:
    """Validate admin JWT and ensure request is from authorized platform administrator."""
    if not authorization:
        raise AuthenticationError("Admin authorization header missing")

    try:
        scheme, token = authorization.split()
        if scheme.lower() != "bearer":
            raise AuthenticationError("Invalid authorization scheme, must be Bearer")
    except ValueError:
        raise AuthenticationError("Invalid authorization header format")

    payload = verify_token(token)
    if not payload:
        raise AuthenticationError("Invalid or expired admin token")

    if not payload.get("is_admin") or payload.get("sub") != "admin":
        raise AuthorizationError("Access denied: Administrative privileges required")

    # Attach admin metadata to payload
    forwarded = request.headers.get("X-Forwarded-For")
    ip = forwarded.split(",")[0].strip() if forwarded else (request.client.host if request.client else "unknown")
    payload["ip_address"] = ip

    return payload
