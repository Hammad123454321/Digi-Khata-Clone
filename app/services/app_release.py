"""Storing uploaded app builds and deciding which installs must update."""
import hashlib
import hmac
import os
import re
import zipfile
from pathlib import Path
from typing import Any, BinaryIO, Dict, List, Optional

from app.core.config import get_settings
from app.core.exceptions import (
    AuthenticationError,
    ConflictError,
    NotFoundError,
    ServiceUnavailableError,
    ValidationError,
)
from app.core.logging import get_logger
from app.models.app_release import AppRelease, AppUpdatePolicy

settings = get_settings()
logger = get_logger(__name__)

VERSION_NAME = re.compile(r"^\d{1,4}\.\d{1,4}\.\d{1,4}$")
CHUNK = 1024 * 1024


def _releases_dir() -> Path:
    path = Path(settings.RELEASES_DIR)
    path.mkdir(parents=True, exist_ok=True)
    return path


def _check_platform(platform: str) -> None:
    if platform not in AppRelease.PLATFORMS:
        raise NotFoundError("Unknown platform")


def check_upload_token(token: Optional[str]) -> None:
    expected = settings.RELEASE_UPLOAD_TOKEN
    if not expected:
        raise ServiceUnavailableError("Release uploads are not configured")
    if not token or not hmac.compare_digest(token.encode(), expected.encode()):
        raise AuthenticationError("Invalid release token")


def release_view(release: AppRelease) -> Dict[str, Any]:
    return {
        "version_name": release.version_name,
        "build_number": release.build_number,
        "size_bytes": release.size_bytes,
        "sha256": release.sha256,
        "notes": release.notes,
        "released_at": release.created_at,
        "file_available": release.file_available,
        "download_url": (
            f"/api/v1/app/{release.platform}/builds/{release.build_number}.apk"
            if release.file_available
            else None
        ),
    }


async def latest_release(platform: str) -> Optional[AppRelease]:
    _check_platform(platform)
    return await AppRelease.find(
        AppRelease.platform == platform,
        AppRelease.file_available == True,  # noqa: E712 (Beanie query)
    ).sort(-AppRelease.build_number).first_or_none()


async def min_build_number(platform: str) -> int:
    policy = await AppUpdatePolicy.find_one(AppUpdatePolicy.platform == platform)
    return policy.min_build_number if policy else 0


async def version_info(platform: str) -> Dict[str, Any]:
    latest = await latest_release(platform)
    return {
        "platform": platform,
        "latest": release_view(latest) if latest else None,
        "min_build_number": await min_build_number(platform),
    }


async def release_file(platform: str, build_number: Optional[int] = None) -> tuple[Path, AppRelease]:
    """Path of a build's file; the newest build when no number is given."""
    _check_platform(platform)
    if build_number is None:
        release = await latest_release(platform)
    else:
        release = await AppRelease.find_one(
            AppRelease.platform == platform,
            AppRelease.build_number == build_number,
        )
    if not release or not release.file_available:
        raise NotFoundError("No build available")
    path = _releases_dir() / release.file_name
    if not path.is_file():
        raise NotFoundError("No build available")
    return path, release


def _is_apk(path: Path) -> bool:
    try:
        with zipfile.ZipFile(path) as archive:
            names = set(archive.namelist())
    except zipfile.BadZipFile:
        return False
    return "AndroidManifest.xml" in names and any(n.endswith(".dex") for n in names)


async def publish(
    platform: str,
    version_name: str,
    build_number: int,
    source: BinaryIO,
    notes: Optional[str] = None,
) -> AppRelease:
    """Store an uploaded build. Builds only move forward."""
    _check_platform(platform)
    if not VERSION_NAME.match(version_name):
        raise ValidationError("version_name must look like 1.2.3")
    if build_number < 1:
        raise ValidationError("build_number must be positive")

    newest = await AppRelease.find(AppRelease.platform == platform).sort(
        -AppRelease.build_number
    ).first_or_none()
    if newest and build_number <= newest.build_number:
        raise ConflictError(
            f"Build {build_number} is not newer than build {newest.build_number}"
        )

    directory = _releases_dir()
    file_name = f"enshaal-khata-{version_name}-{build_number}.apk"
    final_path = directory / file_name
    temp_path = directory / f".{file_name}.part"
    limit = settings.RELEASE_MAX_UPLOAD_MB * CHUNK
    digest = hashlib.sha256()
    size = 0
    try:
        with open(temp_path, "wb") as target:
            while chunk := source.read(CHUNK):
                size += len(chunk)
                if size > limit:
                    raise ValidationError(
                        f"Build is larger than {settings.RELEASE_MAX_UPLOAD_MB} MB"
                    )
                digest.update(chunk)
                target.write(chunk)
        if not _is_apk(temp_path):
            raise ValidationError("The file is not an Android APK")
        os.replace(temp_path, final_path)
    finally:
        temp_path.unlink(missing_ok=True)

    release = AppRelease(
        platform=platform,
        version_name=version_name,
        build_number=build_number,
        file_name=file_name,
        size_bytes=size,
        sha256=digest.hexdigest(),
        notes=(notes or "").strip() or None,
    )
    await release.insert()
    await _prune_files(platform)
    logger.info("app_release_published", platform=platform, build=build_number)
    return release


async def _prune_files(platform: str) -> None:
    """Keep the files of the newest few builds; older ones stay as history."""
    stale = await AppRelease.find(
        AppRelease.platform == platform,
        AppRelease.file_available == True,  # noqa: E712 (Beanie query)
    ).sort(-AppRelease.build_number).skip(max(settings.RELEASE_FILES_KEPT, 1)).to_list()
    for release in stale:
        (_releases_dir() / release.file_name).unlink(missing_ok=True)
        release.file_available = False
        await release.save()


async def history(platform: str, limit: int = 20) -> List[Dict[str, Any]]:
    _check_platform(platform)
    releases = await AppRelease.find(AppRelease.platform == platform).sort(
        -AppRelease.build_number
    ).limit(limit).to_list()
    return [release_view(release) for release in releases]


async def set_min_build_number(platform: str, value: int) -> int:
    """Builds below value must update. It cannot pass the newest build."""
    _check_platform(platform)
    if value < 0:
        raise ValidationError("Minimum build cannot be negative")
    latest = await latest_release(platform)
    if value > (latest.build_number if latest else 0):
        raise ValidationError("Minimum build cannot be newer than the latest build")
    policy = await AppUpdatePolicy.find_one(AppUpdatePolicy.platform == platform)
    if policy is None:
        policy = AppUpdatePolicy(platform=platform, min_build_number=value)
        await policy.insert()
    else:
        policy.min_build_number = value
        await policy.save()
    return value
