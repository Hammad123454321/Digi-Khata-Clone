"""Data-at-rest encryption tests."""
import pytest
from cryptography.fernet import Fernet

from app.core import security
from app.core.security import decrypt_data, encrypt_data, generate_encryption_key


# A fixed, valid Fernet key (no "-" or "_", like a typical configured key).
TEST_KEY = "5pzOylEnM8q1853NHvxWoL4657YKIIbTuqGFbCVkSQo="


@pytest.fixture
def fresh_key_state(monkeypatch):
    """Reset the cached key so each test reads the settings it sets."""
    monkeypatch.setattr(security, "_encryption_key", None)
    monkeypatch.setattr(security, "_fernet_instance", None)
    monkeypatch.setattr(security.settings, "ENCRYPTION_ENABLED", True)


def test_configured_key_encrypts(fresh_key_state, monkeypatch):
    monkeypatch.setattr(security.settings, "ENCRYPTION_KEY", TEST_KEY)
    token = encrypt_data("03211234567")
    assert token != "03211234567"
    assert decrypt_data(token) == "03211234567"


def test_legacy_plaintext_is_returned_unchanged(fresh_key_state, monkeypatch):
    monkeypatch.setattr(security.settings, "ENCRYPTION_KEY", TEST_KEY)
    assert decrypt_data("03211234567") == "03211234567"
    assert decrypt_data("ali@example.com") == "ali@example.com"


def test_invalid_key_is_refused_in_production(fresh_key_state, monkeypatch):
    monkeypatch.setattr(security.settings, "ENCRYPTION_KEY", "not-a-fernet-key")
    monkeypatch.setattr(security.settings, "ENVIRONMENT", "production")
    with pytest.raises(RuntimeError):
        encrypt_data("03211234567")


def test_generated_key_is_a_valid_setting():
    Fernet(generate_encryption_key().encode())
