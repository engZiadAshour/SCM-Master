"""In-memory stand-in for the FreshGuard API (development and tests only).

It mirrors the response shapes and the SQL semantics the real backend uses (case-sensitive
product match, string comparison of timestamps, alert rules), so the agent, gateway and
dashboard can be exercised without Node. Never used in production.
"""
from __future__ import annotations

import json
import random
from datetime import datetime, timedelta, timezone
from typing import Any

import httpx

DEFECTS = ("rotten", "mold", "bruised")
PRODUCTS = ("tomato", "apple", "potato", "orange")
SIZES = ("small", "medium", "large")


def iso(dt: datetime) -> str:
    u = dt.astimezone(timezone.utc)
    return u.strftime("%Y-%m-%dT%H:%M:%S.") + f"{u.microsecond // 1000:03d}Z"


class FakeBackend:
    def __init__(self, *, threshold: float = 0.2, min_sample: int = 50):
        self.threshold, self.min_sample = threshold, min_sample
        self.inspections: list[dict] = []
        self.alerts: list[dict] = []
        self.requests: list[tuple[str, str, dict]] = []
        self.fail_with: tuple[int, dict] | None = None
        self.logged: list[dict] = []
        self.records: dict[str, list[dict]] = {"production": [], "waste": [], "costs": [], "revenue": []}
        self.batches: dict[int, dict] = {}  # line_id -> open batch
        self._next_id = 1

    # ---------------------------------------------------------------- helpers
    def _filtered(self, q: dict) -> list[dict]:
        rows = self.inspections
        if q.get("from"):
            rows = [r for r in rows if r["captured_at"] >= q["from"]]
        if q.get("to"):
            rows = [r for r in rows if r["captured_at"] <= q["to"]]
        if q.get("product_type"):
            rows = [r for r in rows if r["product_type"] == q["product_type"]]  # case-sensitive, like SQLite '='
        if q.get("line_id"):
            rows = [r for r in rows if r["line_id"] == int(q["line_id"])]
        return sorted(rows, key=lambda r: (r["captured_at"], r.get("id", 0)), reverse=True)

    def _range(self, rows: list[dict], key: str, q: dict) -> list[dict]:
        if q.get("from"):
            rows = [r for r in rows if r[key] >= q["from"]]
        if q.get("to"):
            rows = [r for r in rows if r[key] <= q["to"]]
        return rows

    def _batch_for(self, line_id: int, at: str) -> dict:
        if line_id not in self.batches:
            bid = len(self.batches) + 1
            self.batches[line_id] = {"id": bid, "name": f"Line {line_id} {at}", "product_type": None,
                                     "line_id": line_id, "started_at": at, "ended_at": None, "status": "open"}
        return self.batches[line_id]

    def ingest(self, item: dict) -> int:
        row = {"batch_id": None, "image_path": None, "size_category": None, "needs_review": False,
               "model_version": None, "defect_type": None, **item}
        row["id"] = self._next_id
        self._next_id += 1
        batch = self._batch_for(int(row["line_id"]), row["captured_at"])
        row["batch_id"] = row["batch_id"] or batch["id"]
        batch["product_type"] = batch["product_type"] or row["product_type"]
        self.inspections.append(row)
        now = iso(datetime.now(timezone.utc))
        if row["needs_review"]:
            self._alert(row["batch_id"], "needs_review", f"Inspection #{row['id']} ({row['product_type']}) requires review.", None, now)
        rows = [r for r in self.inspections if r["batch_id"] == row["batch_id"]]
        bad = sum(r["status"] == "defective" for r in rows)
        if len(rows) >= self.min_sample and bad / len(rows) > self.threshold:
            since = iso(datetime.now(timezone.utc) - timedelta(minutes=10))
            if not any(a["type"] == "defect_rate" and a["batch_id"] == row["batch_id"] and a["created_at"] >= since for a in self.alerts):
                self._alert(row["batch_id"], "defect_rate", f"Batch {row['batch_id']} defect rate is {bad / len(rows) * 100:.1f}%.", bad / len(rows), now)
        return row["id"]

    def _alert(self, batch_id, type_, message, rate, created_at):
        self.alerts.append({"id": len(self.alerts) + 1, "batch_id": batch_id, "type": type_, "message": message,
                            "defect_rate": rate, "is_read": 0, "created_at": created_at})

    def generate(self, rng: random.Random, *, now: datetime | None = None, anomaly: bool = False, lines: int = 3) -> dict:
        """One random inspection. `anomaly` makes tomatoes on line 2 go bad."""
        now = now or datetime.now(timezone.utc)
        product, line = rng.choice(PRODUCTS), rng.randint(1, lines)
        p_bad = {"tomato": 0.18, "apple": 0.12, "potato": 0.09, "orange": 0.05}[product]
        if anomaly and product == "tomato" and line == 2:
            p_bad = 0.6
        bad = rng.random() < p_bad
        conf = round(rng.uniform(0.72, 0.99), 3)
        return {"product_type": product, "status": "defective" if bad else "good", "confidence": conf,
                "defect_type": rng.choice(DEFECTS) if bad else None, "line_id": line, "captured_at": iso(now),
                "size_category": rng.choice(SIZES), "needs_review": conf < 0.78 and rng.random() < 0.6,
                "model_version": "v1.0"}

    # ---------------------------------------------------------------- routing
    def respond(self, method: str, path: str, q: dict, body: Any = None) -> tuple[int, dict]:
        self.requests.append((method, path, q))
        if self.fail_with:
            return self.fail_with
        counts = lambda: {"batches": len(self.batches), "inspections": len(self.inspections), "alerts": len(self.alerts),
                          "production_records": len(self.records["production"]), "waste_records": len(self.records["waste"]),
                          "costs": len(self.records["costs"]), "revenue": len(self.records["revenue"]), "agent_logs": len(self.logged)}
        if method == "GET":
            if path == "/health":
                return 200, {"status": "ok", "database": "connected", "counts": counts()}
            if path == "/api/internal/overview":
                bad = sum(r["status"] == "defective" for r in self.inspections)
                latest = sorted(self.alerts, key=lambda a: a["created_at"], reverse=True)[:5]
                open_b = max(self.batches.values(), key=lambda b: b["started_at"], default=None)
                return 200, {"counts": counts(), "inspections": {"total": len(self.inspections), "defective": bad},
                             "latest_alerts": [{k: a[k] for k in ("id", "type", "message", "defect_rate", "created_at")} for a in latest],
                             "open_batch": open_b}
            if path == "/api/internal/query/stats":
                rows = self._filtered(q)
                conf = [r["confidence"] for r in rows]
                return 200, {"total": len(rows), "good": sum(r["status"] == "good" for r in rows),
                             "defective": sum(r["status"] == "defective" for r in rows),
                             "average_confidence": sum(conf) / len(conf) if conf else None}
            if path == "/api/internal/query/inspections":
                limit = int(q.get("limit", 100))
                if not 1 <= limit <= 500:
                    return 400, {"error": "limit must be an integer between 1 and 500"}
                return 200, {"inspections": self._filtered(q)[:limit]}
            if path == "/api/supervisor/inspections":
                return 200, {"inspections": self._filtered(q)[: int(q.get("limit", 100))]}
            if path == "/api/quality/stats/defects-by-type":
                counts_: dict = {}
                for r in self._filtered(q):
                    if r["status"] == "defective":
                        counts_[r["defect_type"]] = counts_.get(r["defect_type"], 0) + 1
                return 200, {"defects_by_type": [{"defect_type": k, "count": v} for k, v in sorted(counts_.items(), key=lambda kv: -kv[1])]}
            if path in ("/api/supervisor/alerts", "/api/quality/alerts"):
                rows = [a for a in self.alerts if not (q.get("unread") == "true" and a["is_read"])]
                return 200, {"alerts": sorted(rows, key=lambda a: (a["created_at"], a["id"]), reverse=True)}
            if path == "/api/quality/needs-review":
                rows = [r for r in self._filtered({}) if r["needs_review"]]
                off, lim = int(q.get("offset", 0)), int(q.get("limit", 100))
                return 200, {"inspections": rows[off: off + lim]}
            if path == "/api/supervisor/current-batch":
                cands = [b for b in self.batches.values() if (not q.get("line_id") or b["line_id"] == int(q["line_id"]))]
                batch = max(cands, key=lambda b: b["started_at"], default=None)
                if not batch:
                    return 200, {"batch": None, "total": 0, "good": 0, "defective": 0, "defect_rate": 0}
                rows = [r for r in self.inspections if r["batch_id"] == batch["id"]]
                bad = sum(r["status"] == "defective" for r in rows)
                return 200, {"batch": batch, "total": len(rows), "good": len(rows) - bad, "defective": bad,
                             "defect_rate": bad / len(rows) if rows else 0}
            if path == "/api/manager/summary":
                s = {k: sum(r["amount" if k in ("costs", "revenue") else "quantity"] for r in self._range(v, "recorded_at", q))
                     for k, v in self.records.items()}
                prod, waste = s["production"], s["waste"]
                return 200, {"total_production": prod, "total_waste": waste,
                             "waste_percent": round(waste / prod * 100, 2) if prod else 0,
                             "costs": s["costs"], "revenue": s["revenue"], "net_profit": s["revenue"] - s["costs"]}
            if path == "/api/manager/trends":
                days, out = int(q.get("days", 7)), []
                today = datetime.now(timezone.utc).date()
                for i in range(days - 1, -1, -1):
                    d = str(today - timedelta(days=i))
                    f = lambda k, f_: sum(r[f_] for r in self.records[k] if r["recorded_at"][:10] == d)
                    out.append({"date": d, "production": f("production", "quantity"), "waste": f("waste", "quantity"),
                                "profit": f("revenue", "amount") - f("costs", "amount")})
                return 200, {"trends": out}
            if path == "/api/internal/agent/logs":
                return 200, {"logs": list(reversed(self.logged))[: int(q.get("limit", 100))]}
        if method == "POST":
            if path == "/api/internal/agent/log":
                self.logged.append({**body, "id": len(self.logged) + 1, "created_at": iso(datetime.now(timezone.utc))})
                return 201, {"id": len(self.logged)}
            if path == "/api/ingest/inspection":
                return 201, {"id": self.ingest(body)}
            if path == "/api/ingest/inspections/batch":
                ids = [self.ingest(b) for b in body]
                return 201, {"ids": ids, "count": len(ids)}
            kind = {"/api/manager/production": "production", "/api/manager/waste": "waste",
                    "/api/manager/costs": "costs", "/api/manager/revenue": "revenue"}.get(path)
            if kind:
                rec = {**body, "recorded_at": body.get("recorded_at") or iso(datetime.now(timezone.utc))}
                self.records[kind].append(rec)
                return 201, {"id": len(self.records[kind])}
        return 404, {"error": "not found"}

    # ------------------------------------------------- httpx MockTransport adapter
    def handle(self, request: httpx.Request) -> httpx.Response:
        body = json.loads(request.content) if request.content else None
        status, payload = self.respond(request.method, request.url.path, dict(request.url.params), body)
        return httpx.Response(status, json=payload)
