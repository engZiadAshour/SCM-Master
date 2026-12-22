"""A fake FreshGuard API with live data, so you can run the whole stack without Node.

    python scripts/mock_backend.py --port 3001 --anomaly

Seeds ~90 minutes of history (3 lines, 4 products, business records) and then adds one
inspection every 1.5 s. --anomaly makes tomatoes on line 2 go bad (the demo story: the batch
rate stays low while one product crosses the threshold).
"""
from __future__ import annotations

import argparse
import asyncio
import random
import sys
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import uvicorn  # noqa: E402
from fastapi import FastAPI, Request  # noqa: E402
from fastapi.responses import JSONResponse  # noqa: E402

from freshguard_client.fake_backend import FakeBackend, iso  # noqa: E402


def build(args) -> FastAPI:
    fake, rng = FakeBackend(), random.Random(11)
    now = datetime.now(timezone.utc)
    for i in range(args.seed):
        at = now - timedelta(seconds=(args.seed - i) * 9)
        fake.ingest(fake.generate(rng, now=at, anomaly=args.anomaly and i > args.seed * 0.7, lines=args.lines))
    stamp = iso(now)
    for kind, field, vals in (("production", "quantity", (800, 650)), ("waste", "quantity", (36, 41)),
                              ("costs", "amount", (420.5, 310)), ("revenue", "amount", (1150, 980))):
        for v in vals:
            fake.records[kind].append({field: v, "recorded_at": stamp, "category": "packaging", "reason": "defective"})

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        async def feed():
            while True:
                fake.ingest(fake.generate(rng, anomaly=args.anomaly, lines=args.lines))
                await asyncio.sleep(1.5)
        task = asyncio.create_task(feed())
        yield
        task.cancel()

    app = FastAPI(lifespan=lifespan)

    @app.api_route("/{path:path}", methods=["GET", "POST", "PATCH"])
    async def any_route(path: str, request: Request):
        body = await request.json() if request.method == "POST" and await request.body() else None
        status, payload = fake.respond(request.method, "/" + path, dict(request.query_params), body)
        return JSONResponse(payload, status_code=status)

    return app


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=3001)
    ap.add_argument("--seed", type=int, default=600)
    ap.add_argument("--lines", type=int, default=3)
    ap.add_argument("--anomaly", action="store_true")
    a = ap.parse_args()
    print(f"mock FreshGuard API on http://127.0.0.1:{a.port}  (seed={a.seed}, lines={a.lines}, anomaly={a.anomaly})")
    uvicorn.run(build(a), host="127.0.0.1", port=a.port, log_level="warning")
