"""Sync schemas."""
from typing import List, Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field


class SyncPullRequest(BaseModel):
    """Request to pull changes from server."""

    cursor: Optional[str] = Field(None, description="Last sync cursor (timestamp or sequence)")
    entity_types: Optional[List[str]] = Field(None, description="Filter by entity types")
    limit: int = Field(100, ge=1, le=1000, description="Maximum number of changes to return")


class SyncChangeResponse(BaseModel):
    """Single change response."""

    entity_type: str
    entity_id: str
    action: str
    data: Dict[str, Any]
    sync_timestamp: datetime
    change_id: str


class SyncPullResponse(BaseModel):
    """Response for pull changes."""

    changes: List[SyncChangeResponse]
    next_cursor: Optional[str] = Field(None, description="Cursor for next page")
    has_more: bool = Field(False, description="Whether more changes are available")
    total_count: int = Field(0, description="Total changes available")


class SyncStatusResponse(BaseModel):
    """Sync status response."""

    last_sync_at: Optional[datetime] = Field(None, description="Last successful sync timestamp")
    sync_cursor: Optional[str] = Field(None, description="Current sync cursor")
    pending_changes_count: int = Field(0, description="Number of pending changes on server")
    device_id: str
    is_active: bool

