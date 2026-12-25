"""Business time zones.

Dates a user picks or records (an invoice date, a payment date) are kept as
the business's wall-clock time: a sale at 1 a.m. in Karachi is stored as
01:00, so it falls on the day the shopkeeper sees on the receipt, and the
apps send and show it unchanged. Server timestamps such as created_at are
UTC. When the server itself has to decide what "now" or "today" is for a
business, it uses that business's time zone, never the server's.
"""
from datetime import datetime
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError, available_timezones

DEFAULT_TIMEZONE = "Asia/Karachi"


def validate_timezone(name: str) -> str:
    """Return ``name`` if it is an IANA time zone, else raise ValueError."""
    if name not in available_timezones():
        raise ValueError(f"Unknown time zone '{name}'")
    return name


def business_now(timezone_name: str | None) -> datetime:
    """The business's current wall-clock time, naive, as dates are stored."""
    try:
        zone = ZoneInfo(timezone_name or DEFAULT_TIMEZONE)
    except (ZoneInfoNotFoundError, ValueError):
        zone = ZoneInfo(DEFAULT_TIMEZONE)
    return datetime.now(zone).replace(tzinfo=None)
