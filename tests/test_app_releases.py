"""Android builds: upload by the release workflow, version check, download."""
import hashlib
import io
import zipfile

import pytest

from app.api.admin_deps import get_current_admin
from app.core.config import get_settings
from app.main import app
from app.models.admin import AdminAuditLog
from app.models.app_release import AppRelease, AppUpdatePolicy

TOKEN = "test-release-token"


def _apk(marker: str = "a") -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr("AndroidManifest.xml", "manifest")
        archive.writestr("classes.dex", marker)
    return buffer.getvalue()


@pytest.fixture
async def releases(tmp_path, monkeypatch):
    settings = get_settings()
    monkeypatch.setattr(settings, "RELEASES_DIR", str(tmp_path))
    monkeypatch.setattr(settings, "RELEASE_UPLOAD_TOKEN", TOKEN)
    monkeypatch.setattr(settings, "RELEASE_FILES_KEPT", 2)
    await AppRelease.delete_all()
    await AppUpdatePolicy.delete_all()
    yield tmp_path
    await AppRelease.delete_all()
    await AppUpdatePolicy.delete_all()
    await AdminAuditLog.find(AdminAuditLog.action == "set_min_app_build").delete()
    app.dependency_overrides.pop(get_current_admin, None)


async def _upload(client, build, data=None, token=TOKEN, version="1.0.0"):
    return await client.post(
        "/api/v1/app/releases/android",
        data={"version_name": version, "build_number": str(build), "notes": "Fixes"},
        files={"file": ("app.apk", data if data is not None else _apk(str(build)))},
        headers={"X-Release-Token": token} if token else {},
    )


@pytest.mark.asyncio
async def test_upload_needs_the_release_token(client, releases):
    assert (await _upload(client, 1, token=None)).status_code == 401
    assert (await _upload(client, 1, token="wrong")).status_code == 401
    assert await AppRelease.count() == 0


@pytest.mark.asyncio
async def test_upload_refused_when_no_token_is_configured(client, releases, monkeypatch):
    monkeypatch.setattr(get_settings(), "RELEASE_UPLOAD_TOKEN", "")
    assert (await _upload(client, 1, token="")).status_code == 503


@pytest.mark.asyncio
async def test_upload_rejects_files_that_are_not_apks(client, releases):
    response = await _upload(client, 1, data=b"not a zip")
    assert response.status_code == 422
    assert list(releases.iterdir()) == []


@pytest.mark.asyncio
async def test_published_build_is_offered_and_downloadable(client, releases):
    payload = _apk("first")
    response = await _upload(client, 10203, data=payload, version="1.2.3")
    assert response.status_code == 201, response.text

    response = await client.get("/api/v1/app/version/android")
    assert response.status_code == 200
    body = response.json()
    assert body["min_build_number"] == 0
    assert body["latest"]["version_name"] == "1.2.3"
    assert body["latest"]["build_number"] == 10203
    assert body["latest"]["sha256"] == hashlib.sha256(payload).hexdigest()
    assert body["latest"]["download_url"] == "/api/v1/app/android/builds/10203.apk"

    for url in ("/api/v1/app/android/latest.apk", body["latest"]["download_url"]):
        response = await client.get(url)
        assert response.status_code == 200
        assert response.content == payload
        assert response.headers["content-type"] == "application/vnd.android.package-archive"
        assert "enshaal-khata-1.2.3.apk" in response.headers["content-disposition"]


@pytest.mark.asyncio
async def test_builds_only_move_forward(client, releases):
    assert (await _upload(client, 5)).status_code == 201
    assert (await _upload(client, 5)).status_code == 409
    assert (await _upload(client, 4)).status_code == 409


@pytest.mark.asyncio
async def test_only_the_newest_files_are_kept(client, releases):
    for build in (1, 2, 3):
        assert (await _upload(client, build)).status_code == 201
    assert sorted(p.name for p in releases.iterdir()) == [
        "enshaal-khata-1.0.0-2.apk",
        "enshaal-khata-1.0.0-3.apk",
    ]
    assert (await client.get("/api/v1/app/android/builds/1.apk")).status_code == 404
    assert (await client.get("/api/v1/app/android/builds/2.apk")).status_code == 200


@pytest.mark.asyncio
async def test_no_build_yet(client, releases):
    body = (await client.get("/api/v1/app/version/android")).json()
    assert body["latest"] is None
    assert (await client.get("/api/v1/app/android/latest.apk")).status_code == 404
    assert (await client.get("/api/v1/app/version/ios")).status_code == 404


@pytest.mark.asyncio
async def test_admin_sets_the_minimum_build(client, releases):
    app.dependency_overrides[get_current_admin] = lambda: {"username": "admin"}
    assert (await _upload(client, 7)).status_code == 201

    response = await client.put(
        "/api/v1/admin/app-releases/android/minimum", json={"min_build_number": 8}
    )
    assert response.status_code == 422

    response = await client.put(
        "/api/v1/admin/app-releases/android/minimum", json={"min_build_number": 7}
    )
    assert response.status_code == 200, response.text
    assert (await client.get("/api/v1/app/version/android")).json()["min_build_number"] == 7

    body = (await client.get("/api/v1/admin/app-releases/android")).json()
    assert body["min_build_number"] == 7
    assert [row["build_number"] for row in body["history"]] == [7]
    assert await AdminAuditLog.find(AdminAuditLog.action == "set_min_app_build").count() == 1


@pytest.mark.asyncio
async def test_admin_release_endpoints_need_an_admin(client, releases):
    assert (await client.get("/api/v1/admin/app-releases/android")).status_code == 401
    response = await client.put(
        "/api/v1/admin/app-releases/android/minimum", json={"min_build_number": 0}
    )
    assert response.status_code == 401
