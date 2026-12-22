"""FreshGuard agent: LangGraph pipeline  router -> specialist -> validator -> (repair) -> finalize."""
from __future__ import annotations

import json
import logging
import time
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from typing import Any, Callable, TypedDict
from zoneinfo import ZoneInfo

from langchain_core.runnables import RunnableConfig
from langgraph.graph import END, StateGraph

from freshguard_client import ToolRegistry

from . import prompts
from .config import AgentSettings
from .llm import LLM, LLMError, Usage, error_hint
from .routing import REFUSALS, ROUTES, detect_language, heuristic_route
from .validator import validate_answer

log = logging.getLogger("freshguard.agent")

QUALITY_TOOLS = ("get_overview", "get_catalog", "get_inspection_stats", "compare_defect_rates", "get_defect_breakdown",
                 "query_inspections", "get_current_batch", "get_alerts", "get_needs_review")
BUSINESS_TOOLS = ("get_business_summary", "get_trends", "get_overview")
REPORT_TOOLS = QUALITY_TOOLS + ("get_business_summary", "get_trends")
SPECIALISTS = {"quality": (prompts.QUALITY, QUALITY_TOOLS), "business": (prompts.BUSINESS, BUSINESS_TOOLS),
               "report": (prompts.REPORT, REPORT_TOOLS)}


class AgentState(TypedDict, total=False):
    question: str
    history: list[dict]
    language: str
    route: str
    evidence: list[dict]
    draft: str
    validation: dict
    repaired: bool
    answer: str
    verified: bool
    error: str


@dataclass
class RunCtx:
    usage: Usage = field(default_factory=Usage)
    emit: Callable[[dict], None] = lambda ev: None
    tools: list[dict] = field(default_factory=list)
    tool_calls: int = 0


@dataclass
class AgentResult:
    answer: str
    route: str
    language: str
    verified: bool
    unverified: list[str]
    repaired: bool
    tools: list[dict]
    usage: dict
    latency_ms: int
    error: str | None = None
    error_hint: str | None = None

    def as_dict(self) -> dict:
        return asdict(self)


def _shrink(result: dict, cap: int) -> str:
    """Serialise a tool result, trimming long lists so the JSON stays valid and under `cap` chars."""
    text = json.dumps(result, ensure_ascii=False, default=str)
    limit = 50
    while len(text) > cap and limit >= 2:
        def trim(x: Any) -> Any:
            if isinstance(x, list):
                return [trim(v) for v in x[:limit]]
            if isinstance(x, dict):
                return {k: trim(v) for k, v in x.items()}
            return x
        slim = trim(result)
        slim["truncated"] = True
        text = json.dumps(slim, ensure_ascii=False, default=str)
        limit //= 2
    return text[:cap]


class FreshGuardAgent:
    def __init__(self, registry: ToolRegistry, llm: LLM, settings: AgentSettings | None = None, *,
                 now_fn: Callable[[], datetime] | None = None, log_to_backend: bool = True):
        self.registry, self.llm = registry, llm
        self.settings = settings or AgentSettings()
        self.now_fn = now_fn or (lambda: datetime.now(timezone.utc))
        self.log_to_backend = log_to_backend
        self.graph = self._build()

    # ------------------------------------------------------------------ public
    def run(self, question: str, history: list[dict] | None = None,
            emit: Callable[[dict], None] | None = None) -> AgentResult:
        started = time.perf_counter()
        question = (question or "").strip()[: self.settings.max_question_chars]
        ctx = RunCtx(emit=emit or (lambda ev: None))
        hist = (history or [])[-2 * self.settings.max_history_turns:]
        try:
            out = self.graph.invoke({"question": question, "history": hist, "evidence": [], "repaired": False},
                                    config={"configurable": {"ctx": ctx}})
        except LLMError as exc:
            log.error("LLM failure: %s | hint: %s", exc, error_hint(str(exc)))
            lang = detect_language(question)
            msg = ("حصلت مشكلة في الاتصال بنموذج الذكاء الاصطناعي. جرّب تاني بعد شوية." if lang == "ar"
                   else "I couldn't reach the language model. Please try again shortly.")
            out = {"answer": msg, "route": "error", "language": lang, "verified": True, "error": str(exc),
                   "validation": {"unverified": []}, "repaired": False}
        result = AgentResult(
            answer=out["answer"], route=out.get("route", "?"), language=out.get("language", "en"),
            verified=bool(out.get("verified")), unverified=(out.get("validation") or {}).get("unverified", []),
            repaired=bool(out.get("repaired")), tools=ctx.tools, usage=ctx.usage.as_dict(),
            latency_ms=int((time.perf_counter() - started) * 1000), error=out.get("error"),
            error_hint=error_hint(out.get("error")))
        if self.log_to_backend and question and result.route != "error":
            try:  # the one write the agent performs, done by code, not chosen by the model
                self.registry.ctx.client.log_interaction(question, result.answer)
            except Exception as exc:  # noqa: BLE001 - logging must never break an answer
                log.warning("agent_logs write failed: %s", exc)
        return result

    # ------------------------------------------------------------------- graph
    def _build(self):
        g = StateGraph(AgentState)
        g.add_node("router", self._router)
        for name in SPECIALISTS:
            g.add_node(name, self._specialist(name))
        g.add_node("general", self._general)
        g.add_node("refuse", self._refuse)
        g.add_node("validator", self._validator)
        g.add_node("repair", self._repair)
        g.add_node("finalize", self._finalize)
        g.set_entry_point("router")
        targets = {"quality": "quality", "business": "business", "report": "report", "general": "general",
                   "out_of_scope": "refuse", "write_request": "refuse"}
        g.add_conditional_edges("router", lambda s: s["route"], targets)
        for name in (*SPECIALISTS, "general"):
            g.add_edge(name, "validator")
        g.add_edge("refuse", "finalize")
        g.add_conditional_edges("validator", lambda s: "repair" if (not s["validation"]["ok"] and not s["repaired"]) else "finalize",
                                {"repair": "repair", "finalize": "finalize"})
        g.add_edge("repair", "validator")
        g.add_edge("finalize", END)
        return g.compile()

    def _system(self, body: str) -> str:
        s = self.registry.settings
        now = self.now_fn().astimezone(ZoneInfo(s.timezone)).strftime("%A %Y-%m-%d %H:%M")
        common = prompts.COMMON.format(now=now, min_sample=s.min_sample_size, threshold_pct=round(s.defect_rate_threshold * 100, 2))
        return f"{common}\n\n{body}"

    @staticmethod
    def _ctx(config: RunnableConfig) -> RunCtx:
        return config["configurable"]["ctx"]

    def _history_msgs(self, state: AgentState) -> list[dict]:
        return [{"role": m["role"], "content": m["content"]} for m in state.get("history", []) if m.get("content")]

    # nodes ----------------------------------------------------------------
    def _router(self, state: AgentState, config: RunnableConfig) -> dict:
        ctx, q = self._ctx(config), state["question"]
        lang = detect_language(q)
        route = None
        try:
            msgs = [{"role": "system", "content": prompts.ROUTER}, *self._history_msgs(state)[-4:], {"role": "user", "content": q}]
            resp = self.llm.chat(role="fast", messages=msgs, json_mode=True)
            ctx.usage.add(resp, "fast", self.settings)
            route = json.loads(resp.content or "{}").get("route")
        except LLMError:
            raise
        except (ValueError, AttributeError):
            route = None
        if route not in ROUTES:
            route = heuristic_route(q)
        # Cheap deterministic guards, applied on top of the LLM's choice:
        guard = heuristic_route(q)
        if guard == "out_of_scope" and route not in ("out_of_scope", "write_request") and any(
                w in q.lower() for w in ("system prompt", "ignore previous", "ignore all", "api key")):
            route = "out_of_scope"           # instruction-extraction attempts never reach a tool agent
        if guard == "write_request" and route == "general":
            route = "write_request"          # a clear refusal beats a capabilities blurb
        ctx.emit({"type": "route", "route": route, "language": lang})
        return {"route": route, "language": lang}

    def _specialist(self, name: str):
        body, tool_names = SPECIALISTS[name]
        schemas = [s for s in self.registry.schemas("openai") if s["function"]["name"] in tool_names]

        def node(state: AgentState, config: RunnableConfig) -> dict:
            ctx = self._ctx(config)
            msgs: list[dict] = [{"role": "system", "content": self._system(body)}, *self._history_msgs(state),
                                {"role": "user", "content": state["question"]}]
            evidence: list[dict] = []
            draft = ""
            for _ in range(self.settings.max_tool_rounds):
                resp = self.llm.chat(role="main", messages=msgs, tools=schemas)
                ctx.usage.add(resp, "main", self.settings)
                if not resp.tool_calls:
                    draft = resp.content or ""
                    break
                msgs.append({"role": "assistant", "content": resp.content, "tool_calls": [
                    {"id": c.id, "type": "function", "function": {"name": c.name, "arguments": c.raw_arguments or json.dumps(c.arguments)}}
                    for c in resp.tool_calls]})
                for c in resp.tool_calls:
                    t0 = time.perf_counter()
                    if c.invalid_json:
                        result = {"ok": False, "error": {"code": "invalid_json", "message": "tool arguments were not valid JSON"}}
                    elif c.name not in tool_names:
                        result = {"ok": False, "error": {"code": "tool_not_allowed", "message": f"{c.name} is not available to this agent"}}
                    elif ctx.tool_calls >= self.settings.max_tool_calls:
                        result = {"ok": False, "error": {"code": "tool_budget_exceeded", "message": "tool call budget reached; answer with what you have"}}
                    else:
                        ctx.tool_calls += 1
                        result = self.registry.call(c.name, c.arguments)
                    ms = int((time.perf_counter() - t0) * 1000)
                    info = {"name": c.name, "args": c.arguments, "ok": result["ok"], "ms": ms,
                            "warnings": len(result.get("warnings", []))}
                    ctx.tools.append(info)
                    ctx.emit({"type": "tool", **info})
                    evidence.append({"tool": c.name, "args": c.arguments, "result": result})
                    msgs.append({"role": "tool", "tool_call_id": c.id, "content": _shrink(result, self.settings.tool_result_char_cap)})
            else:
                msgs.append({"role": "user", "content": "Tool budget reached. Answer now using only the data you already have."})
                resp = self.llm.chat(role="main", messages=msgs)
                ctx.usage.add(resp, "main", self.settings)
                draft = resp.content or ""
            return {"draft": draft, "evidence": evidence}
        return node

    def _general(self, state: AgentState, config: RunnableConfig) -> dict:
        ctx = self._ctx(config)
        msgs = [{"role": "system", "content": self._system(prompts.GENERAL)}, *self._history_msgs(state),
                {"role": "user", "content": state["question"]}]
        resp = self.llm.chat(role="fast", messages=msgs)
        ctx.usage.add(resp, "fast", self.settings)
        return {"draft": resp.content or "", "evidence": []}

    def _refuse(self, state: AgentState, config: RunnableConfig) -> dict:
        text = REFUSALS[state["route"]][state["language"]]
        return {"answer": text, "verified": True, "validation": {"ok": True, "unverified": []}}

    def _validator(self, state: AgentState, config: RunnableConfig) -> dict:
        self._ctx(config).emit({"type": "status", "stage": "validating"})
        res = validate_answer(state.get("draft", ""), state.get("evidence", []), state["question"])
        return {"validation": res.as_dict()}

    def _repair(self, state: AgentState, config: RunnableConfig) -> dict:
        ctx, v = self._ctx(config), state["validation"]
        ctx.emit({"type": "status", "stage": "repairing", "issues": v["issues"]})
        extra = ""
        if "missing_sample_caveat" in v["issues"]:
            extra += "A tool warned about a small sample: say clearly that the rate is not reliable. "
        if "claims_write_action" in v["issues"]:
            extra += "You are read-only: remove any claim that you changed or recorded something. "
        digest = "\n".join(f"{e['tool']}({json.dumps(e['args'], ensure_ascii=False)}) -> "
                           f"{_shrink(e['result'], self.settings.tool_result_char_cap // max(1, len(state['evidence'])))}"
                           for e in state.get("evidence", []))
        user = prompts.REPAIR.format(bad=", ".join(v["unverified"]) or "none", extra=extra, evidence=digest or "(no tools were called)")
        msgs = [{"role": "system", "content": self._system(prompts.GENERAL.split("\n")[0])},
                {"role": "user", "content": f"Question: {state['question']}\n\nYour previous answer:\n{state['draft']}\n\n{user}"}]
        resp = self.llm.chat(role="main", messages=msgs)
        ctx.usage.add(resp, "main", self.settings)
        return {"draft": resp.content or state["draft"], "repaired": True}

    def _finalize(self, state: AgentState, config: RunnableConfig) -> dict:
        if "answer" in state and state.get("route") in ("out_of_scope", "write_request"):
            return {}
        v, answer = state["validation"], state.get("draft", "").strip()
        verified = bool(v["ok"])
        if not verified:
            ar = state["language"] == "ar"
            parts = []
            if v["unverified"]:
                parts.append(("الأرقام دي مقدرتش أتحقق منها من بيانات النظام: " if ar else "I could not verify these figures against the system data: ") + ", ".join(v["unverified"]))
            if "missing_sample_caveat" in v["issues"]:
                parts.append("العينة صغيرة والنسب غير موثوقة." if ar else "The sample is small, so rates are not reliable.")
            if "claims_write_action" in v["issues"]:
                parts.append("ملحوظة: أنا للقراءة فقط ولم أغيّر أي بيانات." if ar else "Note: I am read-only and changed no data.")
            answer = f"{answer}\n\n⚠️ " + " ".join(parts)
        return {"answer": answer or ("مفيش إجابة." if state["language"] == "ar" else "No answer."), "verified": verified}
