"""Admin models for email revocation and administrative audit logging."""
from datetime import datetime, timezone
from typing import Optional, Dict, Any
from pydantic import Field
from beanie import Indexed

from app.models.base import BaseModel


class RevokedEmail(BaseModel):
    """Blacklisted/Revoked emails prohibited from registering or logging in."""

    email: Indexed(str, unique=True)
    reason: Optional[str] = None
    revoked_by: str = Field(default="admin")

    class Settings:
        name = "revoked_emails"
        indexes = [
            [("email", 1)],
            [("created_at", -1)],
        ]

    def __repr__(self):
        return f"<RevokedEmail {self.email}>"


class AdminAuditLog(BaseModel):
    """Audit log tracking administrative actions."""

    action: str  # e.g., "revoke_email", "unrevoke_email", "toggle_user_status", "delete_user"
    admin_username: str = Field(default="admin")
    target_id: Optional[str] = None
    target_email: Optional[str] = None
    ip_address: Optional[str] = None
    details: Dict[str, Any] = Field(default_factory=dict)

    class Settings:
        name = "admin_audit_logs"
        indexes = [
            [("created_at", -1)],
            [("action", 1)],
            [("target_email", 1)],
        ]

    def __repr__(self):
        return f"<AdminAuditLog {self.action} on {self.target_email or self.target_id}>"
