"""Agent settings (OpenAI models, limits, price table). Loaded from environment / .env."""
from __future__ import annotations

import os
from dataclasses import dataclass

from dotenv import load_dotenv


@dataclass(frozen=True)
class AgentSettings:
    llm_mode: str = "auto"                 # auto | openai | mock
    openai_api_key: str | None = None
    openai_base_url: str | None = None
    model_fast: str = "gpt-6-luna"         # router, small talk, repair
    model_main: str = "gpt-6-sol"          # tool-using agents
    request_timeout_s: float = 60.0
    max_tool_rounds: int = 5
    max_tool_calls: int = 8
    max_history_turns: int = 6
    max_question_chars: int = 2000
    tool_result_char_cap: int = 12000
    max_output_tokens: int = 1200
    # USD per 1M tokens (input, output). Estimates - verify against OpenAI's pricing page.
    price_fast: tuple[float, float] = (0.10, 0.50)
    price_main: tuple[float, float] = (2.00, 10.00)

    @property
    def resolved_mode(self) -> str:
        if self.llm_mode == "auto":
            return "openai" if self.openai_api_key else "mock"
        return self.llm_mode

    @classmethod
    def from_env(cls) -> "AgentSettings":
        load_dotenv()
        e = os.environ
        base_url = (e.get("OPENAI_BASE_URL") or "").strip() or None
        if e.get("OPENAI_BASE_URL") is not None and base_url is None:
            # An empty OPENAI_BASE_URL in .env makes openai>=3 send requests with no scheme.
            e.pop("OPENAI_BASE_URL", None)
        f = lambda k, d: float(e.get(k, d))
        return cls(
            llm_mode=e.get("LLM_MODE", "auto").lower(),
            openai_api_key=e.get("OPENAI_API_KEY") or None,
            openai_base_url=base_url,
            model_fast=e.get("OPENAI_MODEL_FAST", cls.model_fast),
            model_main=e.get("OPENAI_MODEL_MAIN", cls.model_main),
            request_timeout_s=f("OPENAI_TIMEOUT_S", cls.request_timeout_s),
            price_fast=(f("OPENAI_PRICE_FAST_IN", cls.price_fast[0]), f("OPENAI_PRICE_FAST_OUT", cls.price_fast[1])),
            price_main=(f("OPENAI_PRICE_MAIN_IN", cls.price_main[0]), f("OPENAI_PRICE_MAIN_OUT", cls.price_main[1])),
        )
