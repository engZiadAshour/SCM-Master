"""Thin HTTP client for the FreshGuard backend.

Safety rule enforced here (not in a prompt): the client is read-only, except for the
single allow-listed write used to store the agent's own question/answer log.
"""
from __future__ import annotations

import logging
import time
from typing import Any

import httpx

from .config import Settings

log = logging.getLogger("freshguard.client")

MAX_LOG_CHARS = 10_000


class FreshGuardError(Exception):
    """Base class for client errors."""


class FreshGuardAPIError(FreshGuardError):
    def __init__(self, status: int, message: str):
        super().__init__(f"HTTP {status}: {message}")
        self.status = status
        self.message = message

    @property
    def retryable(self) -> bool:
        return self.status >= 500


class FreshGuardUnavailable(FreshGuardError):
    """The backend could not be reached (connection refused, DNS, timeout)."""


class FreshGuardClient:
    WRITE_ALLOWLIST = frozenset({("POST", "/api/internal/agent/log")})

    def __init__(self, settings: Settings | None = None, *, transport: httpx.BaseTransport | None = None):
        self.settings = settings or Settings.from_env()
        self._http = httpx.Client(
            base_url=self.settings.base_url,
            timeout=self.settings.timeout_s,
            transport=transport,
            headers={"Accept": "application/json"},
        )

    # -- lifecycle ---------------------------------------------------------------
    def close(self) -> None:
        self._http.close()

    def __enter__(self) -> "FreshGuardClient":
        return self

    def __exit__(self, *exc: Any) -> None:
        self.close()

    # -- core --------------------------------------------------------------------
    def _request(self, method: str, path: str, *, params: dict | None = None, json: Any = None) -> Any:
        if method != "GET" and (method, path) not in self.WRITE_ALLOWLIST:
            raise PermissionError(f"{method} {path} is not allowed: the agent client is read-only")
        clean = {k: v for k, v in (params or {}).items() if v is not None}
        attempts = self.settings.max_retries + 1
        for attempt in range(attempts):
            last = attempt == attempts - 1
            try:
                resp = self._http.request(method, path, params=clean or None, json=json)
            except httpx.HTTPError as exc:
                # A timeout on a POST may have been processed: never retry it blindly.
                safe = method == "GET" or isinstance(exc, httpx.ConnectError)
                if last or not safe:
                    raise FreshGuardUnavailable(f"cannot reach backend at {self.settings.base_url}: {exc}") from exc
                time.sleep(0.3 * 2 ** attempt)
                continue
            if resp.status_code >= 500 and method == "GET" and not last:
                log.warning("backend %s on %s, retrying", resp.status_code, path)
                time.sleep(0.3 * 2 ** attempt)
                continue
            return self._parse(resp)
        raise FreshGuardUnavailable("exhausted retries")  # pragma: no cover

    @staticmethod
    def _parse(resp: httpx.Response) -> Any:
        try:
            body = resp.json()
        except ValueError:
            body = None
        if body is None:
            # Not JSON at all: almost always another app (e.g. a Next.js dev server) on the same port.
            ctype = resp.headers.get("content-type", "unknown")
            raise FreshGuardAPIError(
                resp.status_code,
                f"response is not JSON (content-type: {ctype}). This is probably NOT the FreshGuard API - "
                "check that nothing else is using this port and that FRESHGUARD_BASE_URL is correct.")
        if resp.status_code >= 400:
            msg = body.get("error") if isinstance(body, dict) and body.get("error") else resp.text[:200]
            raise FreshGuardAPIError(resp.status_code, msg or "request failed")
        return body

    def _get(self, path: str, **params: Any) -> Any:
        return self._request("GET", path, params=params)

    # -- health / internal -------------------------------------------------------
    def health(self) -> dict:
        return self._get("/health")

    def overview(self) -> dict:
        return self._get("/api/internal/overview")

    def query_inspections(self, *, from_: str | None = None, to: str | None = None,
                          product_type: str | None = None, line_id: int | None = None, limit: int = 100) -> dict:
        return self._get("/api/internal/query/inspections", **{
            "from": from_, "to": to, "product_type": product_type, "line_id": line_id, "limit": limit})

    def query_stats(self, *, from_: str | None = None, to: str | None = None,
                    product_type: str | None = None, line_id: int | None = None) -> dict:
        return self._get("/api/internal/query/stats", **{
            "from": from_, "to": to, "product_type": product_type, "line_id": line_id})

    def agent_logs(self, limit: int = 100) -> dict:
        return self._get("/api/internal/agent/logs", limit=limit)

    # -- supervisor / quality ----------------------------------------------------
    def current_batch(self, line_id: int | None = None) -> dict:
        return self._get("/api/supervisor/current-batch", line_id=line_id)

    def alerts(self, unread_only: bool = False) -> dict:
        return self._get("/api/supervisor/alerts", unread="true" if unread_only else None)

    def defects_by_type(self, *, from_: str | None = None, to: str | None = None) -> dict:
        return self._get("/api/quality/stats/defects-by-type", **{"from": from_, "to": to})

    def needs_review(self, limit: int = 100, offset: int = 0) -> dict:
        return self._get("/api/quality/needs-review", limit=limit, offset=offset)

    def inspection(self, inspection_id: int) -> dict:
        return self._get(f"/api/quality/inspections/{int(inspection_id)}")

    # -- manager (read side only) ------------------------------------------------
    def summary(self, *, from_: str | None = None, to: str | None = None) -> dict:
        return self._get("/api/manager/summary", **{"from": from_, "to": to})

    def trends(self, days: int = 7) -> dict:
        return self._get("/api/manager/trends", days=days)

    # -- the only write ----------------------------------------------------------
    def log_interaction(self, question: str, answer: str) -> dict:
        """Store the agent's own Q&A in agent_logs (both fields must be non-empty)."""
        q, a = (question or "").strip(), (answer or "").strip()
        if not q or not a:
            raise ValueError("question and answer must be non-empty")
        return self._request("POST", "/api/internal/agent/log",
                             json={"question": q[:MAX_LOG_CHARS], "answer": a[:MAX_LOG_CHARS]})
