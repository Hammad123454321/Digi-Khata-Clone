"""Rate limiting utilities backed by Redis."""
from typing import Awaitable, Callable

from fastapi import Request

from app.core.config import get_settings
from app.core.exceptions import RateLimitError
from app.core.redis_client import get_redis

settings = get_settings()


async def check_rate_limit(identifier: str, limit: int, window: int) -> bool:
    """Count one hit for ``identifier``; False once ``limit`` is exceeded in ``window`` seconds."""
    redis = await get_redis()
    key = f"rate_limit:{identifier}:{window}"
    current = await redis.incr(key)
    if current == 1:
        await redis.expire(key, window)
    return current <= limit


def ip_rate_limit(scope: str, limit: int, window: int = 3600) -> Callable[[Request], Awaitable[None]]:
    """Dependency limiting calls to an endpoint per client IP.

    Mobile carriers put many users behind one address, so these limits are
    generous backstops; per-account limits do the real work. Behind a proxy,
    run uvicorn with FORWARDED_ALLOW_IPS so the client address is the user's.
    """

    async def dependency(request: Request) -> None:
        if not settings.RATE_LIMIT_ENABLED:
            return
        client_ip = request.client.host if request.client else "unknown"
        if not await check_rate_limit(f"{scope}:{client_ip}", limit, window):
            raise RateLimitError(
                "Too many requests. Please try again later.",
                details={"retry_after": window},
            )

    return dependency
