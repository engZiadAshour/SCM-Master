from datetime import datetime, timezone

import pytest

from freshguard_client.time_utils import resolve_period, to_utc_iso

NOW = datetime(2026, 12, 6, 10, 0, tzinfo=timezone.utc)


def test_today_in_cairo_winter_is_utc_plus_2():
    p = resolve_period("today", now=NOW)
    assert p.from_iso == "2026-12-05T22:00:00.000Z"
    assert p.to_iso == "2026-12-06T21:59:59.999Z"


def test_today_in_cairo_summer_uses_dst():
    summer = datetime(2026, 7, 15, 10, 0, tzinfo=timezone.utc)
    p = resolve_period("today", now=summer)
    assert p.from_iso == "2026-07-14T21:00:00.000Z"  # UTC+3


def test_just_after_cairo_midnight_is_still_new_day():
    now = datetime(2026, 12, 5, 22, 30, tzinfo=timezone.utc)  # 00:30 Dec 6 in Cairo
    assert resolve_period("today", now=now).from_iso == "2026-12-05T22:00:00.000Z"


def test_yesterday_and_last_7d():
    assert resolve_period("yesterday", now=NOW).from_iso == "2026-12-04T22:00:00.000Z"
    p = resolve_period("last_7d", now=NOW)
    assert p.from_iso == "2026-11-29T22:00:00.000Z" and p.to_iso == "2026-12-06T21:59:59.999Z"


def test_last_24h_is_rolling():
    p = resolve_period("last_24h", now=NOW)
    assert p.from_iso == "2026-12-05T10:00:00.000Z" and p.to_iso == "2026-12-06T10:00:00.000Z"


def test_explicit_date_and_range():
    assert resolve_period("2026-10-30", now=NOW).from_iso == "2026-10-29T22:00:00.000Z"
    p = resolve_period("2026-10-01..2026-10-31", now=NOW)
    assert p.to_iso.startswith("2026-10-31T")


def test_all_time_has_no_bounds():
    p = resolve_period("all_time", now=NOW)
    assert p.from_iso is None and p.to_iso is None


def test_arabic_alias():
    assert resolve_period("امبارح", now=NOW).label == "yesterday"


@pytest.mark.parametrize("bad", ["next week", "2026-13-45", "2026-10-31..2026-10-01", "2020-01-01..2026-12-31"])
def test_invalid_periods_raise(bad):
    with pytest.raises(ValueError):
        resolve_period(bad, now=NOW)


def test_naive_datetime_rejected():
    with pytest.raises(ValueError):
        to_utc_iso(datetime(2026, 1, 1))
