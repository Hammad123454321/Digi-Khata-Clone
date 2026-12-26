"""Production refuses public admin credentials, and errors never echo a foreign Origin."""
import pytest
from starlette.requests import Request
from fastapi.responses import JSONResponse

from app.core.config import get_settings
from app.core.secrets import SecretsValidator
from app.main import _add_cors_headers

settings = get_settings()
PUBLISHED_HASH = "$2b$12$HuSoAuZmS0iLwtr.S0hQYen5Wt.ftzg40iLqhqsVT/fRN/TN1xNpO"
ADMIN_ERROR = "ADMIN_PASSWORD_HASH (your own bcrypt hash)"


@pytest.fixture
def production(monkeypatch):
    monkeypatch.setattr(settings, "ENVIRONMENT", "production")
    monkeypatch.setattr(settings, "CORS_ORIGINS", ["https://app.example.com"])
    monkeypatch.setattr(settings, "ADMIN_PASSWORD_PLAIN", "")
    return monkeypatch


@pytest.mark.parametrize(
    "plain, hashed, refused",
    [
        ("", "", True),
        ("", PUBLISHED_HASH, True),
        ("Admin@DigiKhata2026!", "", True),
        ("", "$2b$12$someoneelsesownhashxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx", False),
        ("a-private-password", "", False),
    ],
)
def test_production_refuses_missing_or_public_admin_password(production, plain, hashed, refused):
    production.setattr(settings, "ADMIN_PASSWORD_PLAIN", plain)
    production.setattr(settings, "ADMIN_PASSWORD_HASH", hashed)
    missing = SecretsValidator.validate_production_secrets()
    assert (ADMIN_ERROR in missing) is refused


def test_default_admin_hash_is_empty():
    from app.core.config import Settings

    assert Settings.model_fields["ADMIN_PASSWORD_HASH"].default == ""


def _response_for(origin):
    headers = [(b"origin", origin.encode())] if origin else []
    request = Request({"type": "http", "headers": headers})
    response = JSONResponse({})
    _add_cors_headers(request, response)
    return response


def test_unhandled_error_does_not_echo_a_foreign_origin(production):
    response = _response_for("https://evil.example")
    assert "access-control-allow-origin" not in response.headers


def test_unhandled_error_allows_a_configured_origin(production):
    response = _response_for("https://app.example.com")
    assert response.headers["access-control-allow-origin"] == "https://app.example.com"
    assert response.headers["vary"] == "Origin"
