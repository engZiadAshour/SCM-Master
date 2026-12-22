"""LLM abstraction: OpenAI implementation plus a rule-based MockLLM for offline demos and tests.

The agent only depends on the `LLM.chat` signature, so tests inject scripted fakes.
"""
from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, field
from typing import Any, Protocol

from freshguard_client.normalize import PRODUCT_MAP, normalize_arabic

from .config import AgentSettings
from .routing import detect_language, heuristic_route


class LLMError(Exception):
    pass


_KEY = re.compile(r"(sk-[A-Za-z0-9_\-*.]{4,}|Bearer\s+[A-Za-z0-9_\-.]{8,})")


def redact(text: str) -> str:
    """Never let an API key (even a masked one from an error message) reach logs or the UI."""
    return _KEY.sub("sk-***", text)


def error_hint(message: str | None) -> str | None:
    """Short, actionable explanation for the most common OpenAI failures."""
    m = (message or "").lower()
    if any(x in m for x in ("model_not_found", "notfounderror", "does not exist", "no such model")):
        return "model name not found for this key: run scripts/check_openai.py and fix OPENAI_MODEL_FAST / OPENAI_MODEL_MAIN"
    if any(x in m for x in ("authenticationerror", "incorrect api key", "invalid_api_key", "401")):
        return "the API key was rejected: check OPENAI_API_KEY in .env"
    if any(x in m for x in ("insufficient_quota", "billing", "exceeded your current quota")):
        return "the OpenAI account has no credit or quota left"
    if any(x in m for x in ("permissiondenied", "403", "does not have access")):
        return "this key has no access to that model"
    if any(x in m for x in ("ratelimit", "429", "rate limit")):
        return "OpenAI rate limit reached: wait a little and retry"
    if any(x in m for x in ("unsupported", "badrequesterror", "invalid_request", "unrecognized request argument")):
        return "the model rejected a request parameter: run scripts/check_openai.py and send its output"
    if any(x in m for x in ("connection", "timeout", "timed out")):
        return "cannot reach OpenAI: check internet, proxy or OPENAI_BASE_URL"
    return None


@dataclass
class ToolCall:
    id: str
    name: str
    arguments: dict
    raw_arguments: str = ""
    invalid_json: bool = False


@dataclass
class LLMResponse:
    content: str | None
    tool_calls: list[ToolCall] = field(default_factory=list)
    prompt_tokens: int = 0
    completion_tokens: int = 0
    model: str = ""


class LLM(Protocol):
    name: str

    def chat(self, *, role: str, messages: list[dict], tools: list[dict] | None = None,
             json_mode: bool = False) -> LLMResponse: ...


@dataclass
class Usage:
    prompt_tokens: int = 0
    completion_tokens: int = 0
    calls: int = 0
    cost_usd: float = 0.0

    def add(self, resp: LLMResponse, role: str, s: AgentSettings) -> None:
        price = s.price_fast if role == "fast" else s.price_main
        self.prompt_tokens += resp.prompt_tokens
        self.completion_tokens += resp.completion_tokens
        self.calls += 1
        self.cost_usd += (resp.prompt_tokens * price[0] + resp.completion_tokens * price[1]) / 1_000_000

    def as_dict(self) -> dict:
        return {"prompt_tokens": self.prompt_tokens, "completion_tokens": self.completion_tokens,
                "calls": self.calls, "cost_usd": round(self.cost_usd, 6)}


def build_openai_client(settings: AgentSettings, *, timeout: float | None = None, max_retries: int = 2) -> Any:
    """Create an OpenAI SDK client, guarding against an empty OPENAI_BASE_URL in the environment."""
    from openai import OpenAI  # imported lazily so mock mode works without the key

    base_url = (settings.openai_base_url or "").strip() or None
    if base_url is None and os.environ.get("OPENAI_BASE_URL") is not None and not os.environ["OPENAI_BASE_URL"].strip():
        base_url = "https://api.openai.com/v1"
    return OpenAI(
        api_key=settings.openai_api_key,
        base_url=base_url,
        timeout=settings.request_timeout_s if timeout is None else timeout,
        max_retries=max_retries,
    )


def _needs_no_reasoning_for_tools(exc: Exception) -> bool:
    msg = str(exc).lower()
    return "reasoning_effort" in msg and "'none'" in msg


def chat_completions_create(client: Any, kwargs: dict[str, Any], no_reasoning_models: set[str] | None = None) -> Any:
    """Call Chat Completions, retrying with reasoning_effort='none' for models that require it with tools."""
    model = kwargs.get("model", "")
    call_kwargs = dict(kwargs)
    if "tools" in call_kwargs and no_reasoning_models is not None and model in no_reasoning_models:
        call_kwargs.setdefault("reasoning_effort", "none")
    try:
        return client.chat.completions.create(**call_kwargs)
    except Exception as exc:
        if "tools" in call_kwargs and "reasoning_effort" not in call_kwargs and _needs_no_reasoning_for_tools(exc):
            if no_reasoning_models is not None and model:
                no_reasoning_models.add(model)
            return client.chat.completions.create(**{**call_kwargs, "reasoning_effort": "none"})
        raise


class OpenAIChat:
    """Chat Completions with function calling (works across OpenAI model families)."""

    def __init__(self, settings: AgentSettings):
        if not settings.openai_api_key:
            raise LLMError("OPENAI_API_KEY is not set (or use LLM_MODE=mock for an offline demo)")
        self.settings = settings
        self.name = "openai"
        self._no_reasoning_models: set[str] = set()
        self._client = build_openai_client(settings)

    def chat(self, *, role: str, messages: list[dict], tools: list[dict] | None = None,
             json_mode: bool = False) -> LLMResponse:
        model = self.settings.model_fast if role == "fast" else self.settings.model_main
        kwargs: dict[str, Any] = {"model": model, "messages": messages,
                                  "max_completion_tokens": self.settings.max_output_tokens}
        if tools:
            kwargs.update(tools=tools, tool_choice="auto")
        if json_mode:
            kwargs["response_format"] = {"type": "json_object"}
        try:
            resp = chat_completions_create(self._client, kwargs, self._no_reasoning_models)
        except Exception as exc:  # openai raises many subclasses; the agent only needs one
            raise LLMError(redact(f"{type(exc).__name__}: {exc}")) from exc
        msg = resp.choices[0].message
        calls = []
        for tc in msg.tool_calls or []:
            raw = tc.function.arguments or "{}"
            try:
                args, bad = json.loads(raw), False
                if not isinstance(args, dict):
                    args, bad = {}, True
            except ValueError:
                args, bad = {}, True
            calls.append(ToolCall(tc.id, tc.function.name, args, raw, bad))
        u = resp.usage
        return LLMResponse(msg.content, calls, getattr(u, "prompt_tokens", 0) or 0,
                           getattr(u, "completion_tokens", 0) or 0, model)


# --------------------------------------------------------------------- mock ----------

_PERIODS = (("all_time", r"recorded|all history|all_time|كل السجل|المسجلة|كل الفحوصات"),
            ("yesterday", r"yesterday|امبارح|امس|أمس"), ("last_7d", r"week|اسبوع|أسبوع|7 days|سبعه ايام"),
            ("this_month", r"month|شهر"), ("last_24h", r"24 ?h|24 hours|٢٤ ساعه|24 ساعه"))


class MockLLM:
    """Keyword-driven stand-in so the whole stack runs without an API key.

    It calls sensible tools and writes answers using ONLY numbers from tool results.
    It is a plumbing/demo aid, NOT a measure of real answer quality.
    """

    name = "mock"

    def chat(self, *, role: str, messages: list[dict], tools: list[dict] | None = None,
             json_mode: bool = False) -> LLMResponse:
        question = next((m["content"] for m in reversed(messages) if m["role"] == "user"), "")
        system = messages[0]["content"] if messages and messages[0]["role"] == "system" else ""
        ar = detect_language(question) == "ar"
        if json_mode:
            return self._resp(json.dumps({"route": heuristic_route(question)}), question)
        if not tools:
            if "Rewrite your answer" in question:
                return self._resp("(mock) " + question[:200], question)
            text = ("أهلاً! أنا مساعد FreshGuard. أقدر أحلل نسب العيوب والتنبيهات والـ batches والإنتاج والتكاليف. اسألني مثلاً عن نسبة العيب النهاردة."
                    if ar else "Hi! I'm the FreshGuard assistant. I can analyse defect rates, alerts, batches, production, costs and revenue. Try asking about today's defect rate.")
            return self._resp(text, question)
        tool_msgs = [m for m in messages if m["role"] == "tool"]
        if not tool_msgs:
            agent = re.search(r"\[AGENT:(\w+)\]", system)
            plan = self._plan(agent.group(1) if agent else "quality", question)
            calls = [ToolCall(f"mock_{i}", n, a, json.dumps(a)) for i, (n, a) in enumerate(plan)]
            return LLMResponse(None, calls, len(question) // 4 + 50, 20 * len(calls), "mock")
        return self._resp(self._compose(tool_msgs, ar), question)

    @staticmethod
    def _resp(text: str, prompt: str) -> LLMResponse:
        return LLMResponse(text, [], len(prompt) // 4 + 30, len(text) // 4 + 5, "mock")

    @staticmethod
    def _plan(agent: str, question: str) -> list[tuple[str, dict]]:
        q = normalize_arabic(question.lower())
        period = next((p for p, rx in _PERIODS if re.search(rx, q)), "today")
        product = next((v for k, v in PRODUCT_MAP.items() if k in q), None) or next(
            (p for p in ("tomato", "apple", "potato", "orange") if p in q), None)
        has = lambda rx: re.search(rx, q) is not None
        if agent == "business":
            plan = [("get_business_summary", {"period": period})]
            if has(r"trend|اتجاه|ترند|اخر \d+ يوم|آخر"):
                plan.append(("get_trends", {"days": 7}))
            return plan
        if agent == "report":
            plan = [("get_overview", {}), ("get_inspection_stats", {"period": period}),
                    ("get_defect_breakdown", {"period": period}),
                    ("compare_defect_rates", {"period": period, "group_by": "product_type"}),
                    ("get_alerts", {"limit": 5}), ("get_business_summary", {"period": period})]
            return plan
        if has(r"alert|تنبيه|انذار"):
            return [("get_alerts", {"limit": 10})]
        if has(r"review|مراجع"):
            return [("get_needs_review", {"limit": 10})]
        if has(r"batch|دفعه|باتش"):
            return [("get_current_batch", {})]
        if has(r"catalog|which products|what products|products are|المنتجات"):
            return [("get_catalog", {})]
        if has(r"\bline|lines|خط|خطوط") and not product:
            return [("compare_defect_rates", {"period": period, "group_by": "line_id"})]
        if has(r"type|types|نوع|انواع|breakdown|rotten|mold|bruis|عفن|فاسد|كدمات"):
            args = {"period": period}
            if product:
                args["product_type"] = product
            return [("get_defect_breakdown", args)]
        if has(r"worst|compare|ranking|highest|which product|اسوا|قارن|اعلي|اي منتج|ايه اسوا"):
            return [("compare_defect_rates", {"period": period, "group_by": "product_type"})]
        if has(r"latest|recent|show|list|اخر|اعرض|هات"):
            return [("query_inspections", {"period": period, "status": "defective", "limit": 5})]
        args = {"period": period}
        if product:
            args["product_type"] = product
        return [("get_inspection_stats", args)]

    @staticmethod
    def _compose(tool_msgs: list[dict], ar: bool) -> str:
        lines: list[str] = []
        caveat = False
        for m in tool_msgs:
            try:
                r = json.loads(m["content"])
            except ValueError:
                continue
            if not r.get("ok"):
                msg = r.get("error", {}).get("message", "error")
                lines.append(("تعذّر جلب جزء من البيانات: " if ar else "Could not fetch part of the data: ") + msg)
                continue
            d, w = r["data"], r.get("warnings", [])
            caveat = caveat or any("Small sample" in x for x in w)
            lines += MockLLM._summarize(d, ar)
        if caveat:
            lines.append("⚠️ العينة صغيرة، فالنسب دي مش موثوقة." if ar else "⚠️ Small sample: treat these rates as indicative only.")
        if not lines:
            lines.append("مفيش بيانات مطابقة." if ar else "No matching data.")
        head = "ده اللي ظهر في بيانات النظام:" if ar else "Here is what the system data shows:"
        return head + "\n" + "\n".join(f"- {x}" for x in lines)

    @staticmethod
    def _summarize(d: dict, ar: bool) -> list[str]:
        out: list[str] = []
        per = (d.get("period") or {}).get("label")
        if "defect_rate_percent" in d and "total" in d:
            if d["total"] == 0:
                return ["مفيش فحوصات مطابقة." if ar else "No inspections match."]
            flt = (d.get("filters") or {}).get("product_type")
            pre = f"{flt}: " if flt else ""
            out.append((f"{pre}نسبة العيب {d['defect_rate_percent']}% ({d['defective']} من {d['total']} فحص) - الفترة {per or 'الحالية'}"
                        if ar else f"{pre}defect rate {d['defect_rate_percent']}% ({d['defective']} of {d['total']} inspections), period {per or 'current'}"))
        for g in d.get("groups", []) or []:
            out.append(f"{g['group']}: {g['defect_rate_percent']}% ({g['defective']} / {g['total']})")
        if isinstance(d.get("by_type"), list):
            for t in d["by_type"]:
                out.append(f"{t['defect_type']}: {t['count']} ({t['share_percent']}%)")
        if "alerts" in d:
            kinds = ", ".join(f"{k} {v}" for k, v in d["by_type"].items())
            out.append((f"إجمالي التنبيهات {d['total_matching']} ({kinds})" if ar else f"{d['total_matching']} alerts ({kinds})"))
        if "inspections" in d and isinstance(d["inspections"], list) and d["inspections"] and "id" in d["inspections"][0]:
            for i in d["inspections"][:5]:
                st = ("معيب" if i["status"] == "defective" else "سليم") if ar else i["status"]
                out.append(f"#{i['id']} {i['product_type']} {st} {i.get('defect_type') or ''}".strip())
            if ar:
                out.append(f"عدد الصفوف المعروضة {len(d['inspections'])}")
        if "total_production" in d:
            out.append((f"الإنتاج {d['total_production']}، الهدر {d['total_waste']}، التكاليف {d['costs']}، الإيراد {d['revenue']}، صافي الربح {d['net_profit']}"
                        if ar else f"production {d['total_production']}, waste {d['total_waste']}, costs {d['costs']}, revenue {d['revenue']}, net profit {d['net_profit']}"))
        if "trends" in d:
            out.append(f"{len(d['trends'])} days of trend data")
        if "product_types" in d:
            out.append(("المنتجات: " if ar else "products: ") + ", ".join(d["product_types"]))
        if "scope" in d and "inspections" in d and isinstance(d["inspections"], dict):
            i = d["inspections"]
            out.append((f"إجمالي الفحوصات {i['total']} منها {i['defective']} معيب" if ar else f"{i['total']} inspections overall, {i['defective']} defective"))
        if d.get("batch") and "total" in d:
            out.append((f"الـ batch المفتوح: {d['total']} فحص، نسبة العيب {d['defect_rate_percent']}%" if ar
                        else f"open batch: {d['total']} inspections, defect rate {d['defect_rate_percent']}%"))
        return out


def build_llm(settings: AgentSettings) -> LLM:
    mode = settings.resolved_mode
    if mode == "mock":
        return MockLLM()
    if mode == "openai":
        return OpenAIChat(settings)
    raise LLMError(f"unknown LLM_MODE '{settings.llm_mode}' (use auto, openai or mock)")
