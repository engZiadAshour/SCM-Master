"""Polls the FreshGuard API and turns it into a live state plus change events.

FreshGuard has no push channel, so every `interval` seconds we ask only for rows newer than the
last one seen (cheap), update the in-memory aggregates incrementally, and every `reconcile_every`
seconds replace them with authoritative numbers from the stats endpoints (limits drift).
"""
from __future__ import annotations

import asyncio
import logging
import time
from collections import Counter, deque
from datetime import datetime, timedelta, timezone
from typing import Any, Callable

from freshguard_client import FreshGuardClient, Settings
from freshguard_client.client import FreshGuardError
from freshguard_client.models import Alert, Inspection
from freshguard_client.time_utils import resolve_period, to_utc_iso

from .events import EventBus

log = logging.getLogger("freshguard.poller")

FEED_MAX, ALERTS_MAX, SERIES_MINUTES, ROW_CAP = 100, 50, 120, 500


def _parse(ts: str) -> datetime | None:
    try:
        dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
    except (ValueError, AttributeError):
        return None
    return (dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)).astimezone(timezone.utc)


def _minute(ts: str) -> str | None:
    dt = _parse(ts)
    return dt.strftime("%Y-%m-%dT%H:%M:00.000Z") if dt else None


def _compact(i: Inspection) -> dict:
    return {"id": i.id, "product_type": i.product_type, "status": i.status, "defect_type": i.defect_type,
            "line_id": i.line_id, "confidence": i.confidence, "captured_at": i.captured_at,
            "needs_review": i.needs_review, "size_category": i.size_category}


class Poller:
    def __init__(self, client: FreshGuardClient, settings: Settings, bus: EventBus, *, interval: float = 2.0,
                 reconcile_every: float = 30.0, alerts_every: float = 15.0, heartbeat_every: float = 10.0,
                 fallback_all_history: bool = False,
                 now_fn: Callable[[], datetime] | None = None):
        self.client, self.settings, self.bus = client, settings, bus
        self.interval, self.reconcile_every = interval, reconcile_every
        self.alerts_every, self.heartbeat_every = alerts_every, heartbeat_every
        self.fallback_all_history = fallback_all_history
        self.now_fn = now_fn or (lambda: datetime.now(timezone.utc))
        self.feed: deque[dict] = deque(maxlen=FEED_MAX)           # newest first
        self.alerts: list[dict] = []                              # newest first
        self.backend: dict = {"ok": None, "latency_ms": None, "error": None, "since": None}
        self._reset_counters()
        self._arrivals: deque[float] = deque()
        self._unread = 0
        self.state: dict = self._build_state()
        self._day: str | None = None
        self._cursor: str | None = None
        self._seen: set[int] = set()
        self._seen_order: deque[int] = deque()
        self._last_recon = self._last_alerts = self._last_emit = 0.0
        self._known_alerts: dict[int, bool] = {}
        self._force_recon = False
        self._last_sig = None
        self._reconciliation_period = "today"

    # ---------------------------------------------------------------- counters
    def _reset_counters(self) -> None:
        self.total = self.good = self.defective = self.review = 0
        self.review_exact = True
        self.conf_sum = 0.0
        self.by_product: dict[str, list[int]] = {}
        self.by_line: dict[str, list[int]] = {}
        self.by_defect: Counter = Counter()
        self.buckets: dict[str, list[int]] = {}

    def _mark_seen(self, i: int) -> None:
        self._seen.add(i)
        self._seen_order.append(i)
        while len(self._seen_order) > 5000:
            self._seen.discard(self._seen_order.popleft())

    def _apply(self, r: Inspection) -> None:
        bad = r.status == "defective"
        self.total += 1
        self.defective += bad
        self.good += not bad
        self.conf_sum += r.confidence or 0.0
        self.review += bool(r.needs_review)
        for table, key in ((self.by_product, r.product_type), (self.by_line, str(r.line_id))):
            row = table.setdefault(key, [0, 0])
            row[0] += 1
            row[1] += bad
        if bad:
            self.by_defect[r.defect_type or "unspecified"] += 1
        self._bucket(r)

    def _bucket(self, r: Inspection) -> None:
        key = _minute(r.captured_at)
        if key:
            b = self.buckets.setdefault(key, [0, 0])
            b[0] += 1
            b[1] += r.status == "defective"
            while len(self.buckets) > SERIES_MINUTES:
                self.buckets.pop(min(self.buckets))

    # ------------------------------------------------------------- one tick
    def poll_once(self) -> list[tuple[str, Any]]:
        """Blocking: one polling round. Returns the events to publish."""
        events: list[tuple[str, Any]] = []
        t0 = time.monotonic()
        try:
            now = self.now_fn()
            period = resolve_period("today", now=now, tz_name=self.settings.timezone)
            if self._day != period.from_iso or self._force_recon or t0 - self._last_recon >= self.reconcile_every:
                self._reconcile(period, now)
                self._last_recon, self._force_recon, self._day = t0, False, period.from_iso
            else:
                self._incremental(events)
            if t0 - self._last_alerts >= self.alerts_every or self._last_alerts == 0:
                events += self._poll_alerts()
                self._last_alerts = t0
            ok = {"ok": True, "latency_ms": int((time.monotonic() - t0) * 1000), "error": None, "since": self.backend.get("since")}
            if not self.backend["ok"]:
                ok["since"] = to_utc_iso(now)
                events.append(("backend", ok))
            self.backend = ok
        except FreshGuardError as exc:
            if self.backend["ok"] is not False:
                self.backend = {"ok": False, "latency_ms": None, "error": str(exc)[:200], "since": to_utc_iso(self.now_fn())}
                events.append(("backend", self.backend))
            else:
                self.backend = {**self.backend, "error": str(exc)[:200]}
        self.state = self._build_state()
        sig = self._signature()
        if sig != self._last_sig or t0 - self._last_emit >= self.heartbeat_every:
            events.append(("state", self.state))
            self._last_sig, self._last_emit = sig, t0
        return events

    def _incremental(self, events: list) -> None:
        raw = self.client.query_inspections(from_=self._cursor, limit=200)
        rows = [Inspection.model_validate(r) for r in raw.get("inspections", [])]
        fresh = [r for r in rows if r.id not in self._seen]
        if len(rows) >= 200 and len(fresh) == len(rows):
            self._force_recon = True          # burst larger than one page: resync from the stats endpoints
        fresh.sort(key=lambda r: (r.captured_at, r.id))
        for r in fresh:
            self._mark_seen(r.id)
            self._apply(r)
            self.feed.appendleft(_compact(r))
            self._arrivals.append(time.monotonic())
            if self._cursor is None or r.captured_at > self._cursor:
                self._cursor = r.captured_at
        if fresh:
            events.append(("feed", [_compact(r) for r in reversed(fresh)]))

    def _reconcile(self, period, now: datetime) -> None:
        to = to_utc_iso(now)                  # same upper bound for rows and stats keeps them consistent
        today_rows = [Inspection.model_validate(r) for r in self.client.query_inspections(from_=period.from_iso, to=to, limit=ROW_CAP).get("inspections", [])]
        overall = self.client.query_stats(from_=period.from_iso, to=to)
        use_all_history = self.fallback_all_history and int(overall.get("total") or 0) == 0
        if use_all_history:
            rows = [Inspection.model_validate(r) for r in self.client.query_inspections(limit=ROW_CAP).get("inspections", [])]
            overall = self.client.query_stats()
            reconciliation_period = "all_history"
        else:
            rows = today_rows
            reconciliation_period = "today"
        s, c = self.settings, self.client
        products = sorted({r.product_type for r in rows})
        lines = sorted({r.line_id for r in rows if r.line_id is not None})
        if use_all_history:
            pstats = {p: c.query_stats(product_type=p) for p in products}
            lstats = {str(l): c.query_stats(line_id=l) for l in lines}
            defects = c.defects_by_type().get("defects_by_type", [])
        else:
            pstats = {p: c.query_stats(from_=period.from_iso, to=to, product_type=p) for p in products}
            lstats = {str(l): c.query_stats(from_=period.from_iso, to=to, line_id=l) for l in lines}
            defects = c.defects_by_type(from_=period.from_iso, to=to).get("defects_by_type", [])
        self._reset_counters()
        self.total, self.good, self.defective = (int(overall.get(k) or 0) for k in ("total", "good", "defective"))
        self.conf_sum = float(overall.get("average_confidence") or 0) * self.total
        self.by_product = {p: [int(v.get("total") or 0), int(v.get("defective") or 0)] for p, v in pstats.items()}
        self.by_line = {l: [int(v.get("total") or 0), int(v.get("defective") or 0)] for l, v in lstats.items()}
        self.by_defect = Counter({(d.get("defect_type") or "unspecified"): int(d.get("count") or 0) for d in defects})
        self.review = sum(1 for r in rows if r.needs_review)
        self.review_exact = len(rows) < ROW_CAP
        self._reconciliation_period = reconciliation_period
        for r in reversed(rows):
            self._bucket(r)
            self._mark_seen(r.id)
        self._cursor = rows[0].captured_at if rows else period.from_iso
        if not self.feed:
            self.feed.extend(_compact(r) for r in rows[:50])

    def _poll_alerts(self) -> list[tuple[str, Any]]:
        items = [Alert.model_validate(a) for a in self.client.alerts().get("alerts", [])]
        items.sort(key=lambda a: (a.created_at or "", a.id), reverse=True)
        first = not self._known_alerts
        new = [a for a in items if a.id not in self._known_alerts]
        self._known_alerts = {a.id: a.is_read for a in items}
        self._unread = sum(1 for a in items if not a.is_read)
        self.alerts = [a.model_dump() for a in items[:ALERTS_MAX]]
        return [] if first or not new else [("alerts", [a.model_dump() for a in reversed(new)])]

    # ---------------------------------------------------------------- state
    def _signature(self):
        k = self.state["kpis"]
        return (k["total"], k["defective"], k["needs_review"], k["unread_alerts"], self.backend["ok"], len(self.state["series"]))

    def _build_state(self) -> dict:
        s = self.settings
        thr, mins = s.defect_rate_threshold, s.min_sample_size

        def rate(bad: int, tot: int):
            return round(bad / tot, 4) if tot else None

        def entry(key: str, v: list[int]) -> dict:
            r = rate(v[1], v[0])
            return {"key": key, "total": v[0], "defective": v[1], "rate": r, "low_sample": v[0] < mins,
                    "above": bool(r is not None and v[0] >= mins and r > thr)}

        r = rate(self.defective, self.total)
        now_m = time.monotonic()
        while self._arrivals_ready() and now_m - self._arrivals[0] > 60:
            self._arrivals.popleft()
        series, window = [], deque(maxlen=5)
        for key in sorted(self.buckets):
            n, bad = self.buckets[key]
            window.append((n, bad))
            wn, wb = sum(x[0] for x in window), sum(x[1] for x in window)
            series.append({"t": key, "n": n, "rate": rate(bad, n), "rolling": rate(wb, wn)})
        total_defects = sum(self.by_defect.values())
        return {
            "ts": to_utc_iso(self.now_fn()), "tz": s.timezone, "range": getattr(self, "_reconciliation_period", "today"),
            "threshold": thr, "min_sample": mins,
            "backend": self.backend,
            "kpis": {"total": self.total, "good": self.good, "defective": self.defective, "defect_rate": r,
                     "avg_confidence": round(self.conf_sum / self.total, 4) if self.total else None,
                     "needs_review": self.review, "needs_review_exact": self.review_exact,
                     "unread_alerts": self._unread, "throughput_per_min": len(self._arrivals),
                     "sample_ok": self.total >= mins, "above_threshold": bool(r is not None and self.total >= mins and r > thr)},
            "by_product": sorted((entry(k, v) for k, v in self.by_product.items()), key=lambda e: -(e["rate"] or 0)),
            "by_line": sorted((entry(k, v) for k, v in self.by_line.items()), key=lambda e: e["key"]),
            "by_defect": [{"key": k, "count": n, "share": round(n / total_defects, 4)} for k, n in self.by_defect.most_common()],
            "series": series,
        }

    def _arrivals_ready(self) -> bool:
        return bool(self._arrivals)

    def snapshot(self) -> dict:
        return {"state": self.state, "feed": list(self.feed), "alerts": self.alerts}

    # ------------------------------------------------------------ async loop
    async def run(self) -> None:
        while True:
            t0 = time.monotonic()
            try:
                for name, data in await asyncio.to_thread(self.poll_once):
                    self.bus.publish(name, data)
            except Exception:  # noqa: BLE001 - the loop must survive anything
                log.exception("poll failed")
            await asyncio.sleep(max(0.2, self.interval - (time.monotonic() - t0)))
