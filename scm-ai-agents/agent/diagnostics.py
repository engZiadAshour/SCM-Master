"""Checks that the OpenAI key and the configured model IDs actually work (no data is sent except tiny test prompts)."""
from __future__ import annotations

import difflib
import time
from typing import Any

from .config import AgentSettings
from .llm import build_openai_client, chat_completions_create, error_hint, redact

_DUMMY_TOOL = {"type": "function", "function": {"name": "ping", "description": "Health check.",
                                                "parameters": {"type": "object", "properties": {}}}}


def check_openai(settings: AgentSettings, client: Any = None) -> dict:
    """Return {available, list_error, checks:[{role, model, ok, ms, tokens, error, hint, did_you_mean}]}."""
    if client is None:
        client = build_openai_client(settings, timeout=30, max_retries=0)
    out: dict = {"available": [], "list_error": None, "checks": []}
    try:
        ids = sorted(m.id for m in client.models.list())
        out["available"] = [i for i in ids if i.startswith(("gpt", "chatgpt", "o1", "o3", "o4"))]
    except Exception as exc:  # noqa: BLE001
        out["list_error"] = redact(f"{type(exc).__name__}: {exc}")
    plans = (
        ("fast", settings.model_fast, {"messages": [{"role": "system", "content": "Answer with JSON only."},
                                                    {"role": "user", "content": 'Return {"ok": true}'}],
                                       "response_format": {"type": "json_object"}}),
        ("main", settings.model_main, {"messages": [{"role": "user", "content": "Call the ping tool."}],
                                       "tools": [_DUMMY_TOOL], "tool_choice": "auto"}),
    )
    for role, model, extra in plans:
        res: dict = {"role": role, "model": model, "ok": False, "ms": None, "tokens": None, "error": None,
                     "hint": None, "did_you_mean": []}
        t0 = time.perf_counter()
        try:
            r = chat_completions_create(client, {"model": model, "max_completion_tokens": 400, **extra})
            res.update(ok=True, ms=int((time.perf_counter() - t0) * 1000))
            u = getattr(r, "usage", None)
            if u:
                res["tokens"] = f"{u.prompt_tokens}+{u.completion_tokens}"
        except Exception as exc:  # noqa: BLE001
            res["error"] = redact(f"{type(exc).__name__}: {exc}")[:400]
            res["hint"] = error_hint(res["error"])
            res["did_you_mean"] = difflib.get_close_matches(model, out["available"], n=3, cutoff=0.4)
        out["checks"].append(res)
    return out
