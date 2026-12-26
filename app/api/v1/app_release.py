"""Installable app builds: version check, download and CI upload."""
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, Header, UploadFile
from fastapi.responses import FileResponse

from app.core.rate_limit import ip_rate_limit
from app.services import app_release

router = APIRouter(prefix="/app", tags=["App releases"])

APK_TYPE = "application/vnd.android.package-archive"


@router.get("/version/{platform}")
async def get_version(platform: str):
    """Newest build and the oldest build still allowed to run.

    Public: the app checks it before anyone signs in.
    """
    return await app_release.version_info(platform)


def _apk_response(path, release) -> FileResponse:
    return FileResponse(
        path,
        media_type=APK_TYPE,
        filename=f"enshaal-khata-{release.version_name}.apk",
        headers={"Cache-Control": "no-cache"},
    )


@router.get(
    "/{platform}/latest.apk",
    dependencies=[Depends(ip_rate_limit("app_download", 60))],
)
async def download_latest(platform: str):
    """The newest build, for a link that never changes."""
    path, release = await app_release.release_file(platform)
    return _apk_response(path, release)


@router.get(
    "/{platform}/builds/{build_number}.apk",
    dependencies=[Depends(ip_rate_limit("app_download", 60))],
)
async def download_build(platform: str, build_number: int):
    """One exact build, so an update downloads what the version check named."""
    path, release = await app_release.release_file(platform, build_number)
    return _apk_response(path, release)


@router.post(
    "/releases/{platform}",
    status_code=201,
    dependencies=[Depends(ip_rate_limit("app_upload", 10))],
)
async def upload_release(
    platform: str,
    file: UploadFile = File(...),
    version_name: str = Form(...),
    build_number: int = Form(...),
    notes: Optional[str] = Form(None),
    x_release_token: Optional[str] = Header(None),
):
    """Publish a build. Called by the release workflow with its token."""
    app_release.check_upload_token(x_release_token)
    release = await app_release.publish(
        platform=platform,
        version_name=version_name,
        build_number=build_number,
        source=file.file,
        notes=notes,
    )
    return app_release.release_view(release)
