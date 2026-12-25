"""Security utilities for authentication and encryption."""
import base64
import binascii
import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional

from cryptography.fernet import Fernet, InvalidToken
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC
from jose import JWTError, jwt
from passlib.context import CryptContext

from app.core.config import get_settings

settings = get_settings()

# Password hashing context
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# Encryption key management
_encryption_key: Optional[bytes] = None
_fernet_instance: Optional[Fernet] = None


def _get_encryption_key() -> bytes:
    """Return the Fernet key for data at rest.

    ENCRYPTION_KEY is a Fernet key: the url-safe base64 encoding of 32 bytes,
    passed to Fernet as is. Decoding it first made every encryption fail, so
    "encrypted" fields were silently stored as plaintext.
    """
    global _encryption_key
    if _encryption_key is not None:
        return _encryption_key

    key = (settings.ENCRYPTION_KEY or "").encode()
    try:
        Fernet(key)
        _encryption_key = key
    except (ValueError, TypeError):
        # A per-process key makes everything it encrypts unreadable after a
        # restart, so it is only acceptable outside production.
        if settings.is_production:
            raise RuntimeError(
                "ENCRYPTION_KEY must be a Fernet key (url-safe base64 of 32 bytes)"
            )
        _encryption_key = Fernet.generate_key()

    return _encryption_key


def _get_fernet() -> Fernet:
    """Get Fernet instance for encryption/decryption."""
    global _fernet_instance
    if _fernet_instance is None:
        _fernet_instance = Fernet(_get_encryption_key())
    return _fernet_instance


def encrypt_data(data: str) -> str:
    """Encrypt sensitive data at rest."""
    if not settings.ENCRYPTION_ENABLED:
        return data

    encrypted = _get_fernet().encrypt(data.encode())
    return base64.b64encode(encrypted).decode()


def decrypt_data(encrypted_data: str) -> str:
    """Decrypt sensitive data at rest.

    Values that are not tokens of this key are returned unchanged: rows
    written while encryption was broken, or through sync push, hold
    plaintext.
    """
    if not settings.ENCRYPTION_ENABLED:
        return encrypted_data

    try:
        token = base64.b64decode(encrypted_data.encode(), validate=True)
        return _get_fernet().decrypt(token).decode()
    except (InvalidToken, binascii.Error, ValueError):
        return encrypted_data


def generate_encryption_key() -> str:
    """Generate a new value for ENCRYPTION_KEY."""
    return Fernet.generate_key().decode()


def rotate_encryption_key(new_key: Optional[str] = None) -> str:
    """Rotate encryption key. Returns the new key."""
    global _encryption_key, _fernet_instance

    key = new_key.encode() if new_key else Fernet.generate_key()
    try:
        fernet = Fernet(key)
    except (ValueError, TypeError) as e:
        raise ValueError(f"Invalid encryption key: {e}")

    _encryption_key, _fernet_instance = key, fernet
    return key.decode()


def _bcrypt_safe(value: str) -> bytes:
    """Encode and truncate to bcrypt's 72-byte limit."""
    return value.encode("utf-8")[:72]


def verify_password(plain_password: str, hashed_password: str) -> bool:
    """Verify a password against its hash."""
    try:
        return pwd_context.verify(plain_password, hashed_password)
    except Exception:
        # Fall back to the bcrypt library directly if passlib's backend probe
        # is broken (passlib 1.7.4 + bcrypt>=4.1 incompatibility).
        import bcrypt

        try:
            return bcrypt.checkpw(
                _bcrypt_safe(plain_password),
                hashed_password.encode("utf-8"),
            )
        except Exception:
            return False


def get_password_hash(password: str) -> str:
    """Hash a password."""
    try:
        return pwd_context.hash(password)
    except Exception:
        # Fall back to the bcrypt library directly if passlib's backend probe
        # is broken (passlib 1.7.4 + bcrypt>=4.1 incompatibility), so that PIN
        # and password hashing never 500s.
        import bcrypt

        return bcrypt.hashpw(_bcrypt_safe(password), bcrypt.gensalt()).decode("utf-8")


def generate_otp(length: int = None) -> str:
    """Generate a random OTP."""
    if length is None:
        length = settings.OTP_LENGTH
    return "".join([str(secrets.randbelow(10)) for _ in range(length)])


def create_access_token(data: dict, expires_delta: Optional[timedelta] = None) -> str:
    """Create JWT access token."""
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.now(timezone.utc) + expires_delta
    else:
        expire = datetime.now(timezone.utc) + timedelta(
            minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES
        )
    to_encode.update({"exp": expire, "iat": datetime.now(timezone.utc)})
    encoded_jwt = jwt.encode(to_encode, settings.SECRET_KEY, algorithm=settings.ALGORITHM)
    return encoded_jwt


def create_refresh_token(data: dict) -> str:
    """Create JWT refresh token."""
    to_encode = data.copy()
    expire = datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS)
    to_encode.update({"exp": expire, "iat": datetime.now(timezone.utc), "type": "refresh"})
    encoded_jwt = jwt.encode(to_encode, settings.SECRET_KEY, algorithm=settings.ALGORITHM)
    return encoded_jwt


def verify_token(token: str, token_type: str = "access") -> Optional[dict]:
    """Verify and decode JWT token."""
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[settings.ALGORITHM])
        if token_type == "refresh" and payload.get("type") != "refresh":
            return None
        if token_type == "access" and payload.get("type") == "refresh":
            return None
        return payload
    except JWTError:
        return None


def generate_device_token() -> str:
    """Generate a secure device pairing token."""
    return secrets.token_urlsafe(32)

