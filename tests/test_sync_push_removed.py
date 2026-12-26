"""Devices write through the REST endpoints, which check permissions and encrypt.

The raw sync push wrote entity documents directly, skipping both.
"""
from datetime import datetime, timezone

import pytest


@pytest.mark.asyncio
async def test_raw_sync_push_is_gone(client, test_business, auth_headers):
    headers = {**auth_headers, "X-Business-Id": str(test_business.id), "X-Device-Id": "push-gone"}
    response = await client.post(
        "/api/v1/sync/push",
        json={"changes": [{
            "entity_type": "customer", "entity_id": "x", "action": "create",
            "data": {"name": "Injected"}, "updated_at": datetime.now(timezone.utc).isoformat(),
        }]},
        headers=headers,
    )
    assert response.status_code in (404, 405)
