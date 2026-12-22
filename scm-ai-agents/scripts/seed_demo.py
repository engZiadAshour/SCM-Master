"""Fill a FreshGuard backend with demo data (3 lines, 4 products, a tomato problem on line 2, business records).

    python scripts/seed_demo.py --yes                 # uses FRESHGUARD_BASE_URL from .env
    python scripts/seed_demo.py --yes --minutes 180 --anomaly --no-business

WARNING: this WRITES to the backend database through the public ingest/manager endpoints.
Use it on a demo database, not on real production data.
"""
from __future__ import annotations

import argparse
import os
import random
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import httpx  # noqa: E402
from dotenv import load_dotenv  # noqa: E402

from freshguard_client.fake_backend import FakeBackend, iso  # noqa: E402


def main() -> int:
    load_dotenv()
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-url", default=os.environ.get("FRESHGUARD_BASE_URL", "http://127.0.0.1:3001"))
    ap.add_argument("--minutes", type=int, default=120, help="spread the history over this many minutes")
    ap.add_argument("--count", type=int, default=600)
    ap.add_argument("--lines", type=int, default=3)
    ap.add_argument("--anomaly", action="store_true", help="tomatoes on line 2 get bad in the last 30%% of the history")
    ap.add_argument("--no-business", action="store_true")
    ap.add_argument("--yes", action="store_true", help="skip the confirmation prompt")
    a = ap.parse_args()

    print(f"This will WRITE {a.count} inspections" + ("" if a.no_business else " + business records") + f" to {a.base_url}")
    if not a.yes and input("Continue? [y/N] ").strip().lower() != "y":
        return 1
    rng, gen, now = random.Random(5), FakeBackend(), datetime.now(timezone.utc)
    step = timedelta(minutes=a.minutes) / a.count
    rows = [gen.generate(rng, now=now - step * (a.count - i), lines=a.lines, anomaly=a.anomaly and i > a.count * 0.7)
            for i in range(a.count)]
    with httpx.Client(base_url=a.base_url, timeout=20) as c:
        try:
            ok = c.get("/health").json().get("status") == "ok"
        except httpx.TransportError as exc:
            print(f"error: cannot reach {a.base_url} ({type(exc).__name__}). Is the backend running?")
            return 2
        except ValueError:
            ok = False
        if not ok:
            print(f"error: {a.base_url}/health did not answer like FreshGuard (another app on this port?)")
            return 2
        sent = 0
        for i in range(0, len(rows), 100):
            r = c.post("/api/ingest/inspections/batch", json=rows[i:i + 100])
            if r.status_code != 201:
                print(f"error: ingest rejected a batch: {r.status_code} {r.text[:200]}")
                return 3
            sent += r.json().get("count", 0)
        print(f"ingested {sent} inspections")
        if not a.no_business:
            stamp = iso(now - timedelta(minutes=5))
            records = [("production", {"quantity": q}) for q in (800, 650, 720)] + \
                      [("waste", {"quantity": q, "reason": "defective"}) for q in (36, 41, 30)] + \
                      [("costs", {"amount": v, "category": "packaging"}) for v in (420.5, 310, 150.25)] + \
                      [("revenue", {"amount": v}) for v in (1150, 980, 870)]
            ok = 0
            for kind, body in records:
                r = c.post(f"/api/manager/{kind}", json={**body, "recorded_at": stamp})
                ok += r.status_code == 201
                if r.status_code != 201:
                    print(f"warning: {kind} record rejected: {r.status_code} {r.text[:120]} "
                          "(the backend may require batch_id; add one in the script if so)")
            print(f"recorded {ok}/{len(records)} business records")
        print("health:", c.get("/health").json()["counts"])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
