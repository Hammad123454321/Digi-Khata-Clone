"""Published app builds and the oldest build still allowed to run."""
from typing import ClassVar, Optional

from beanie import Indexed
from pydantic import Field
from pymongo import IndexModel

from app.models.base import BaseModel


class AppRelease(BaseModel):
    """One uploaded build of an installable app."""

    PLATFORMS: ClassVar[tuple] = ("android",)

    platform: str
    version_name: str
    build_number: int
    file_name: str
    size_bytes: int
    sha256: str
    notes: Optional[str] = None
    # Older builds lose their file to save disk; the record stays as history.
    file_available: bool = Field(default=True)

    class Settings:
        name = "app_releases"
        indexes = [
            IndexModel([("platform", 1), ("build_number", -1)], unique=True),
        ]


class AppUpdatePolicy(BaseModel):
    """Builds below min_build_number must update before they can be used."""

    platform: Indexed(str, unique=True)
    min_build_number: int = Field(default=0, ge=0)

    class Settings:
        name = "app_update_policies"
