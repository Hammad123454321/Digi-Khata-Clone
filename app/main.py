"""Main FastAPI application."""
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.encoders import jsonable_encoder
from prometheus_client import make_asgi_app
import sentry_sdk
from sentry_sdk.integrations.fastapi import FastApiIntegration
from sentry_sdk.integrations.redis import RedisIntegration

from app.core.config import get_settings
from app.core.logging import setup_logging, get_logger
from app.core.database import init_db, close_db
from app.core.redis_client import close_redis
from app.core.middleware import LoggingMiddleware
from app.core.exceptions import BaseAppException
from app.core.secrets import validate_startup_secrets
from app.core.translations import translate, get_user_language
from app.services.scheduler import start_scheduler, stop_scheduler
from app.api.v1.router import api_router

settings = get_settings()
logger = get_logger(__name__)


def init_sentry() -> None:
    """Initialize Sentry SDK for error tracking."""
    if settings.SENTRY_DSN and settings.is_production:
        sentry_sdk.init(
            dsn=settings.SENTRY_DSN,
            environment=settings.SENTRY_ENVIRONMENT,
            integrations=[
                FastApiIntegration(),
                RedisIntegration(),
            ],
            traces_sample_rate=0.1,  # 10% of transactions
            profiles_sample_rate=0.1,  # 10% of profiles
            send_default_pii=False,  # Don't send PII
        )
        logger.info("sentry_initialized", environment=settings.SENTRY_ENVIRONMENT)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan events."""
    # Startup
    setup_logging()
    validate_startup_secrets()
    init_sentry()
    logger.info("application_starting", environment=settings.ENVIRONMENT)
    await init_db()
    start_scheduler()
    logger.info("application_started")
    yield
    # Shutdown
    logger.info("application_shutting_down")
    stop_scheduler()
    await close_db()
    await close_redis()
    logger.info("application_shutdown")


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    lifespan=lifespan,
    docs_url="/docs" if not settings.is_production else None,
    redoc_url="/redoc" if not settings.is_production else None,
)

# CORS middleware - use settings for production security
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS if settings.is_production else ["*"],
    allow_credentials=settings.CORS_ALLOW_CREDENTIALS,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["*"],
)

# Logging middleware
app.add_middleware(LoggingMiddleware)

# Exception handlers
from fastapi import Request
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from bson.errors import InvalidId

def _add_cors_headers(request: Request, response: JSONResponse) -> None:
    """CORS headers for responses built outside CORSMiddleware.

    Unhandled exceptions are answered by Starlette's outermost middleware, so
    CORSMiddleware never sees them. Mirror its policy here instead of echoing
    whatever Origin the caller sent.
    """
    origin = request.headers.get("origin")
    if not origin:
        return
    if not settings.is_production:
        response.headers["Access-Control-Allow-Origin"] = "*"
    elif origin in settings.CORS_ORIGINS:
        response.headers["Access-Control-Allow-Origin"] = origin
        response.headers["Vary"] = "Origin"
        if settings.CORS_ALLOW_CREDENTIALS:
            response.headers["Access-Control-Allow-Credentials"] = "true"


@app.exception_handler(BaseAppException)
async def app_exception_handler(request: Request, exc: BaseAppException):
    """Handle custom application exceptions."""
    response = JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.message, "details": exc.details},
    )
    return response

@app.exception_handler(StarletteHTTPException)
async def http_exception_handler(request: Request, exc: StarletteHTTPException):
    """Handle HTTP exceptions."""
    language = get_user_language(request=request)
    
    # Translate common error messages
    detail = exc.detail
    if isinstance(detail, str):
        # Try to translate if it matches a known key
        translated = translate(detail.lower().replace(" ", "_"), language)
        if translated != detail.lower().replace(" ", "_"):
            detail = translated
    
    response = JSONResponse(
        status_code=exc.status_code,
        content={"detail": detail},
    )
    return response

@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request: Request, exc: RequestValidationError):
    """Handle validation errors."""
    def _sanitize_validation_errors(raw_errors: list[dict]) -> list[dict]:
        sanitized: list[dict] = []
        for error in raw_errors:
            # "input" echoes the submitted value (PINs, OTPs, phones, or the
            # whole body for model-level errors) into responses and logs.
            item = {key: value for key, value in error.items() if key not in ("input", "url")}
            ctx = item.get("ctx")
            if isinstance(ctx, dict):
                item["ctx"] = {
                    key: (str(value) if isinstance(value, Exception) else value)
                    for key, value in ctx.items()
                }
            sanitized.append(item)
        return sanitized

    # Log validation errors for debugging
    errors = _sanitize_validation_errors(exc.errors())
    logger.warning(
        "validation_error",
        path=request.url.path,
        method=request.method,
        errors=errors,
    )
    response = JSONResponse(
        status_code=422,
        content=jsonable_encoder({"detail": errors}),
    )
    return response

@app.exception_handler(InvalidId)
async def invalid_object_id_handler(request: Request, exc: InvalidId):
    """A malformed resource id cannot match any record: answer 404, not 500.

    bson's InvalidId is not a ValueError, so the per-service
    ``except (ValueError, TypeError)`` guards around PydanticObjectId() miss it.
    """
    language = get_user_language(request=request)
    response = JSONResponse(
        status_code=404,
        content={"detail": translate("resource_not_found", language)},
    )
    return response

@app.exception_handler(Exception)
async def general_exception_handler(request: Request, exc: Exception):
    """Handle all other exceptions."""
    language = get_user_language(request=request)
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    response = JSONResponse(
        status_code=500,
        content={"detail": translate("internal_server_error", language)},
    )
    _add_cors_headers(request, response)
    return response


# Include routers
app.include_router(api_router, prefix=settings.API_V1_PREFIX)

# Health check
@app.get("/health")
async def health_check():
    """Health check endpoint."""
    return {"status": "healthy", "version": settings.APP_VERSION}


# Mount Admin Web Portal
import os
from fastapi.staticfiles import StaticFiles


class RevalidatedStaticFiles(StaticFiles):
    """Static files the browser checks on every load, so a deploy shows at once."""

    def file_response(self, *args, **kwargs):
        response = super().file_response(*args, **kwargs)
        response.headers["Cache-Control"] = "no-cache"
        return response


admin_static_dir = os.path.join(os.path.dirname(__file__), "static", "admin")
if os.path.isdir(admin_static_dir):
    app.mount("/admin", RevalidatedStaticFiles(directory=admin_static_dir, html=True), name="admin_portal")


# Metrics endpoint (if enabled)
if settings.ENABLE_METRICS:
    metrics_app = make_asgi_app()
    app.mount("/metrics", metrics_app)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "app.main:app",
        host=settings.SERVER_HOST,
        port=settings.SERVER_PORT,
        reload=settings.DEBUG,
    )

