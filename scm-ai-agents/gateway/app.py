"""FastAPI gateway: live state over SSE, streaming chat, and the dashboard itself."""
from __future__ import annotations

import asyncio
import json
import logging
import os
import re
import time
import uuid
from collections import defaultdict, deque
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import FileResponse, JSONResponse, StreamingResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from agent import AgentSettings, SessionStore, build_agent
from freshguard_client import FreshGuardClient, Settings, ToolRegistry

from .events import EventBus
from .poller import Poller

log = logging.getLogger("freshguard.gateway")
STATIC = Path(__file__).parent / "static"


class ChatIn(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    session_id: str | None = Field(None, max_length=64, pattern=r"^[A-Za-z0-9_-]+$")


def sse(event: str, data: Any) -> str:
    return f"event: {event}\ndata: {json.dumps(data, ensure_ascii=False, default=str)}\n\n"


def chunk_text(text: str, size: int = 28) -> list[str]:
    """Split on whitespace boundaries so the dashboard can type the answer out."""
    parts, cur = [], ""
    for tok in re.findall(r"\S+\s*|\s+", text):
        if len(cur) + len(tok) > size and cur:
            parts.append(cur)
            cur = ""
        cur += tok
    return parts + ([cur] if cur else [])


class RateLimiter:
    def __init__(self, limit: int, window_s: float = 60.0):
        self.limit, self.window = limit, window_s
        self._hits: dict[str, deque] = defaultdict(deque)

    def allow(self, key: str) -> bool:
        now, q = time.monotonic(), self._hits[key]
        while q and now - q[0] > self.window:
            q.popleft()
        if len(q) >= self.limit:
            return False
        q.append(now)
        return True


class UsageMeter:
    def __init__(self) -> None:
        self.questions = self.verified = self.prompt = self.completion = self.latency_ms = 0
        self.cost = 0.0

    def add(self, result: dict) -> None:
        self.questions += 1
        self.verified += bool(result["verified"])
        self.prompt += result["usage"]["prompt_tokens"]
        self.completion += result["usage"]["completion_tokens"]
        self.cost += result["usage"]["cost_usd"]
        self.latency_ms += result["latency_ms"]

    def snapshot(self) -> dict:
        q = self.questions
        return {"questions": q, "verified_rate": round(self.verified / q, 3) if q else None,
                "prompt_tokens": self.prompt, "completion_tokens": self.completion, "cost_usd": round(self.cost, 5),
                "avg_latency_ms": self.latency_ms // q if q else None}


def create_app(settings: Settings | None = None, *, client: FreshGuardClient | None = None, agent=None,
               agent_settings: AgentSettings | None = None, start_poller: bool = True, poll_interval: float | None = None,
               heartbeat_s: float = 15.0, chat_rate_per_min: int = 20, max_concurrent_chats: int = 3) -> FastAPI:
    settings = settings or Settings.from_env()
    client = client or FreshGuardClient(settings)
    agent_settings = agent_settings or AgentSettings.from_env()
    if agent is None:
        agent = build_agent(ToolRegistry(client, settings), agent_settings)
    bus = EventBus()
    poller = Poller(
        client,
        settings,
        bus,
        interval=poll_interval or float(os.environ.get("POLL_INTERVAL_S", "2")),
        fallback_all_history=os.environ.get("POLL_FALLBACK_ALL_HISTORY", "true").strip().lower() in {"1", "true", "yes"},
    )
    sessions, limiter, meter = SessionStore(), RateLimiter(chat_rate_per_min), UsageMeter()
    sem = asyncio.Semaphore(max_concurrent_chats)

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        task = asyncio.create_task(poller.run()) if start_poller else None
        yield
        if task:
            task.cancel()
        client.close()

    app = FastAPI(title="FreshGuard Gateway", lifespan=lifespan)
    app.state.bus, app.state.poller, app.state.agent, app.state.meter = bus, poller, agent, meter
    app.mount("/static", StaticFiles(directory=STATIC), name="static")

    @app.get("/")
    async def index() -> FileResponse:
        return FileResponse(STATIC / "index.html", headers={"Cache-Control": "no-cache"})

    @app.get("/api/health")
    async def health() -> dict:
        return {"gateway": "ok", "backend": poller.state["backend"], "stream_clients": bus.subscribers,
                "llm": {"mode": getattr(agent.llm, "name", "?"), "fast": agent_settings.model_fast, "main": agent_settings.model_main},
                "usage": meter.snapshot()}

    @app.get("/api/state")
    async def state() -> dict:
        return poller.snapshot()

    @app.get("/api/stream")
    async def stream(request: Request) -> StreamingResponse:
        q = bus.subscribe()          # subscribe first so nothing published after the snapshot is lost

        async def gen():
            try:
                yield sse("snapshot", poller.snapshot())
                while True:
                    if await request.is_disconnected():
                        break
                    try:
                        name, data = await asyncio.wait_for(q.get(), timeout=heartbeat_s)
                    except asyncio.TimeoutError:
                        yield ": keepalive\n\n"
                        continue
                    yield sse(name, data)
            finally:
                bus.unsubscribe(q)

        return StreamingResponse(gen(), media_type="text/event-stream",
                                 headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"})

    @app.post("/api/chat")
    async def chat(body: ChatIn, request: Request) -> StreamingResponse:
        ip = request.client.host if request.client else "?"
        if not limiter.allow(ip):
            raise HTTPException(429, "too many questions, slow down")
        sid = body.session_id or uuid.uuid4().hex[:12]
        history = sessions.history(sid)
        q: asyncio.Queue = asyncio.Queue()
        loop = asyncio.get_running_loop()
        emit = lambda ev: loop.call_soon_threadsafe(q.put_nowait, ev)   # called from the worker thread

        async def runner() -> None:
            try:
                async with sem:
                    result = await asyncio.to_thread(agent.run, body.message, history, emit)
                q.put_nowait({"type": "result", "result": result.as_dict()})
            except Exception as exc:  # noqa: BLE001
                log.exception("chat failed")
                q.put_nowait({"type": "fatal", "error": str(exc)[:200]})

        task = asyncio.create_task(runner())

        async def gen():
            yield sse("start", {"session_id": sid})
            try:
                while True:
                    ev = await q.get()
                    if ev["type"] == "result":
                        res = ev["result"]
                        for part in chunk_text(res["answer"]):
                            yield sse("answer", {"delta": part})
                            await asyncio.sleep(0.012)
                        sessions.add_turn(sid, body.message, res["answer"])
                        meter.add(res)
                        yield sse("done", {k: res[k] for k in ("route", "language", "verified", "unverified", "repaired",
                                                                 "tools", "usage", "latency_ms", "error_hint")})
                        break
                    if ev["type"] == "fatal":
                        yield sse("error", {"message": ev["error"]})
                        break
                    yield sse(ev["type"], ev)
            finally:
                if not task.done():
                    task.cancel()

        return StreamingResponse(gen(), media_type="text/event-stream",
                                 headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"})

    @app.exception_handler(HTTPException)
    async def http_error(_: Request, exc: HTTPException) -> JSONResponse:
        return JSONResponse({"error": exc.detail}, status_code=exc.status_code)

    return app
