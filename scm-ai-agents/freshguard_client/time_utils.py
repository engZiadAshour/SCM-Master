"""Turn human periods ("today", "last_7d", "2026-10-30") into UTC ISO bounds.

Why this exists: the FreshGuard backend compares timestamps as *strings* and treats
date-only filters as UTC days. A Cairo "today" is not a UTC day, so we always send
full ISO-8601 UTC timestamps with milliseconds and a trailing Z, the same format
JavaScript's toISOString() produces (what the backend stores and compares against).
"""
from __future__ import annotations

import re
from dataclasses import dataclass
from datetime import date, datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

UTC = timezone.utc
_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
_RANGE_RE = re.compile(r"^(\d{4}-\d{2}-\d{2})\.\.(\d{4}-\d{2}-\d{2})$")
MAX_RANGE_DAYS = 366

SUPPORTED_PERIODS = (
    "today", "yesterday", "last_24h", "last_7d", "last_30d", "this_month",
    "all_time", "YYYY-MM-DD", "YYYY-MM-DD..YYYY-MM-DD",
)

_ALIASES = {
    "today": "today", "now": "today", "النهاردة": "today", "النهارده": "today", "اليوم": "today",
    "yesterday": "yesterday", "امبارح": "yesterday", "أمس": "yesterday", "امس": "yesterday",
    "last_24h": "last_24h", "last24h": "last_24h", "24h": "last_24h",
    "last_7d": "last_7d", "last_week": "last_7d", "week": "last_7d", "7d": "last_7d",
    "last_30d": "last_30d", "last_month": "last_30d", "30d": "last_30d",
    "this_month": "this_month", "month": "this_month",
    "all_time": "all_time", "all": "all_time", "alltime": "all_time",
}


@dataclass(frozen=True)
class Period:
    label: str
    from_iso: str | None
    to_iso: str | None
    timezone: str

    def as_dict(self) -> dict:
        return {"label": self.label, "from": self.from_iso, "to": self.to_iso, "timezone": self.timezone}


def to_utc_iso(dt: datetime) -> str:
    """Format an aware datetime as 2026-10-30T08:00:00.000Z."""
    if dt.tzinfo is None:
        raise ValueError("naive datetime not allowed; attach a timezone first")
    u = dt.astimezone(UTC)
    return u.strftime("%Y-%m-%dT%H:%M:%S.") + f"{u.microsecond // 1000:03d}Z"


def _day_start(day: date, tz: ZoneInfo) -> datetime:
    return datetime.combine(day, time.min, tzinfo=tz)


def _day_end(day: date, tz: ZoneInfo) -> datetime:
    return datetime.combine(day, time(23, 59, 59, 999000), tzinfo=tz)


def _parse_date(text: str) -> date:
    try:
        return date.fromisoformat(text)
    except ValueError as exc:
        raise ValueError(f"'{text}' is not a valid calendar date (use YYYY-MM-DD)") from exc


def resolve_period(period: str | None, *, now: datetime | None = None, tz_name: str = "Africa/Cairo") -> Period:
    """Resolve a period expression to UTC ISO bounds (inclusive on both ends)."""
    tz = ZoneInfo(tz_name)
    now = (now or datetime.now(UTC)).astimezone(tz)
    raw = (period or "today").strip()
    key = raw.lower().replace(" ", "_").replace("-", "_") if not _DATE_RE.match(raw) else raw

    def mk(label: str, start: datetime | None, end: datetime | None) -> Period:
        return Period(label, to_utc_iso(start) if start else None, to_utc_iso(end) if end else None, tz_name)

    if _DATE_RE.match(raw):
        d = _parse_date(raw)
        return mk(raw, _day_start(d, tz), _day_end(d, tz))

    m = _RANGE_RE.match(raw)
    if m:
        d1, d2 = _parse_date(m.group(1)), _parse_date(m.group(2))
        if d2 < d1:
            raise ValueError("range end is before range start")
        if (d2 - d1).days + 1 > MAX_RANGE_DAYS:
            raise ValueError(f"range is longer than {MAX_RANGE_DAYS} days")
        return mk(raw, _day_start(d1, tz), _day_end(d2, tz))

    canonical = _ALIASES.get(key) or _ALIASES.get(raw)
    today = now.date()
    if canonical == "today":
        return mk("today", _day_start(today, tz), _day_end(today, tz))
    if canonical == "yesterday":
        y = today - timedelta(days=1)
        return mk("yesterday", _day_start(y, tz), _day_end(y, tz))
    if canonical == "last_24h":
        return mk("last_24h", now - timedelta(hours=24), now)
    if canonical == "last_7d":
        return mk("last_7d", _day_start(today - timedelta(days=6), tz), _day_end(today, tz))
    if canonical == "last_30d":
        return mk("last_30d", _day_start(today - timedelta(days=29), tz), _day_end(today, tz))
    if canonical == "this_month":
        return mk("this_month", _day_start(today.replace(day=1), tz), _day_end(today, tz))
    if canonical == "all_time":
        return mk("all_time", None, None)

    raise ValueError(f"unknown period '{raw}'. Supported: {', '.join(SUPPORTED_PERIODS)}")
