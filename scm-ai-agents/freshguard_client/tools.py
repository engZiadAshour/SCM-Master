"""Agent tools: validated, read-only wrappers over the FreshGuard API.

Design rules (see README):
  * Every tool returns {"ok": bool, "data": ..., "warnings": [...]} or {"ok": False, "error": {...}}.
    Tools never raise to the LLM.
  * All arithmetic (rates, shares, margins) happens here, never in the LLM.
  * Free-text fields coming from the backend are untrusted data: cleaned and truncated.
  * The LLM can only call the tools registered below. None of them writes anything.
"""
from __future__ import annotations

import json
import logging
import re
import time
from collections import Counter
from dataclasses import dataclass, field
from datetime import datetime, timezone
from typing import Any, Callable

from pydantic import BaseModel, ValidationError

from .client import FreshGuardAPIError, FreshGuardClient, FreshGuardUnavailable
from .config import Settings
from .models import (
    Alert, AlertsArgs, BreakdownArgs, CompareArgs, EmptyArgs, Inspection, InspectionsArgs,
    LineArgs, NeedsReviewArgs, PeriodArgs, StatsArgs, StatsResult, TrendsArgs,
)
from .normalize import closest, normalize_defect_type, normalize_product
from .time_utils import Period, resolve_period

log = logging.getLogger("freshguard.tools")

BACKEND_ROW_CAP = 500        # backend rejects limit > 500
MAX_COMPARE_GROUPS = 12
ALERT_REPEAT_WINDOW_MIN = 10  # backend de-duplicates defect_rate alerts per batch in this window


# ---------------------------------------------------------------- helpers -----------

def _ok(data: dict, warnings: list[str] | None = None) -> dict:
    return {"ok": True, "data": data, "warnings": warnings or []}


def _fail(code: str, message: str, **extra: Any) -> dict:
    return {"ok": False, "error": {"code": code, "message": message, **extra}}


_CTRL = re.compile(r"[\x00-\x1f\x7f]+")


def _clean(text: Any, limit: int = 200) -> Any:
    """Backend free text is untrusted: strip control chars, collapse whitespace, truncate."""
    if not isinstance(text, str):
        return text
    t = re.sub(r"\s+", " ", _CTRL.sub(" ", text)).strip()
    return t if len(t) <= limit else t[: limit - 1] + "…"


def _sample_warnings(total: int, s: Settings) -> list[str]:
    if total == 0:
        return ["No inspections match these filters."]
    if total < s.min_sample_size:
        return [f"Small sample: only {total} inspections (the backend alerts only after {s.min_sample_size}). "
                "Do not present this rate as reliable."]
    return []


def _compact(i: Inspection) -> dict:
    return {
        "id": i.id, "batch_id": i.batch_id, "product_type": _clean(i.product_type),
        "status": i.status, "defect_type": _clean(i.defect_type), "line_id": i.line_id,
        "confidence": i.confidence, "captured_at": i.captured_at,
        "size_category": i.size_category, "needs_review": i.needs_review,
    }


def _rows(raw: dict, key: str) -> list[dict]:
    rows = raw.get(key, []) if isinstance(raw, dict) else []
    return rows if isinstance(rows, list) else []


# ---------------------------------------------------------------- context -----------

@dataclass
class ToolContext:
    client: FreshGuardClient
    settings: Settings
    now_fn: Callable[[], datetime] = lambda: datetime.now(timezone.utc)
    mono_fn: Callable[[], float] = time.monotonic
    _catalog: dict | None = field(default=None, repr=False)
    _catalog_at: float = field(default=0.0, repr=False)

    def period(self, text: str | None) -> Period:
        return resolve_period(text, now=self.now_fn(), tz_name=self.settings.timezone)

    def catalog(self, force: bool = False) -> dict:
        """Distinct values seen in the newest 500 inspections.

        Workaround until the backend exposes /api/internal/meta.
        """
        fresh = self._catalog is not None and (self.mono_fn() - self._catalog_at) < self.settings.catalog_ttl_s
        if fresh and not force:
            return self._catalog  # type: ignore[return-value]
        raw = self.client.query_inspections(limit=BACKEND_ROW_CAP)
        rows = [Inspection.model_validate(r) for r in _rows(raw, "inspections")]
        self._catalog = {
            "product_types": sorted({r.product_type for r in rows}),
            "line_ids": sorted({r.line_id for r in rows if r.line_id is not None}),
            "defect_types": sorted({r.defect_type for r in rows if r.defect_type}),
            "size_categories": sorted({r.size_category for r in rows if r.size_category}),
            "model_versions": sorted({r.model_version for r in rows if r.model_version}),
            "sample_size": len(rows),
            "sample_is_complete": len(rows) < BACKEND_ROW_CAP,
        }
        self._catalog_at = self.mono_fn()
        return self._catalog

    def product_hint(self, product: str | None, total: int) -> list[str]:
        """When a product filter matched nothing, say whether the name is even known."""
        if not product or total:
            return []
        known = self.catalog()["product_types"]
        if product in known:
            return []
        near = closest(product, known)
        hint = f" Did you mean: {', '.join(near)}?" if near else ""
        return [f"product_type '{product}' was not seen in recent data (known: {', '.join(known) or 'none'}). "
                f"Matching is case-sensitive.{hint}"]


# ------------------------------------------------------------------ tools -----------

def get_overview(ctx: ToolContext, _: EmptyArgs) -> dict:
    raw = ctx.client.overview()
    insp = raw.get("inspections") or {}
    total, defective = int(insp.get("total") or 0), int(insp.get("defective") or 0)
    alerts = [{**a, "message": _clean(a.get("message"))} for a in _rows(raw, "latest_alerts")]
    data = {
        "scope": "all_time",
        "inspections": {"total": total, "defective": defective,
                        "defect_rate_percent": round(defective / total * 100, 2) if total else None},
        "row_counts": raw.get("counts"),
        "latest_alerts": alerts,
        "open_batch": raw.get("open_batch"),
    }
    return _ok(data, ["Totals are ALL-TIME, not today. open_batch is only the most recently started open "
                      "batch across all lines; use get_current_batch(line_id) per line."])


def get_catalog(ctx: ToolContext, _: EmptyArgs) -> dict:
    cat = ctx.catalog(force=True)
    warnings = ["Derived from the newest <=500 inspections; rare products/lines may be missing."]
    if not cat["sample_is_complete"]:
        warnings.append("More than 500 inspections exist, so this list is a sample.")
    return _ok(cat, warnings)


def get_inspection_stats(ctx: ToolContext, a: StatsArgs) -> dict:
    p, product = ctx.period(a.period), normalize_product(a.product_type)
    raw = ctx.client.query_stats(from_=p.from_iso, to=p.to_iso, product_type=product, line_id=a.line_id)
    stats = StatsResult.from_api(raw, ctx.settings)
    data = {"period": p.as_dict(), "filters": {"product_type": product, "line_id": a.line_id},
            **stats.model_dump(), "threshold": ctx.settings.defect_rate_threshold}
    return _ok(data, _sample_warnings(stats.total, ctx.settings) + ctx.product_hint(product, stats.total))


def compare_defect_rates(ctx: ToolContext, a: CompareArgs) -> dict:
    if a.group_by == "line_id" and a.line_id is not None:
        raise ValueError("cannot group by line_id while also filtering on line_id")
    if a.group_by == "product_type" and a.product_type is not None:
        raise ValueError("cannot group by product_type while also filtering on product_type")
    p, product = ctx.period(a.period), normalize_product(a.product_type)
    cat = ctx.catalog()
    values = list(cat["line_ids"] if a.group_by == "line_id" else cat["product_types"])
    warnings = ["Groups come from values seen in recent data; a group with no recent inspections is not compared."]
    if len(values) > MAX_COMPARE_GROUPS:
        warnings.append(f"Only the first {MAX_COMPARE_GROUPS} of {len(values)} groups were compared.")
        values = values[:MAX_COMPARE_GROUPS]
    rows, empty = [], []
    for v in values:
        kw: dict[str, Any] = {"from_": p.from_iso, "to": p.to_iso, "product_type": product, "line_id": a.line_id}
        kw[a.group_by] = v
        st = StatsResult.from_api(ctx.client.query_stats(**kw), ctx.settings)
        if st.total == 0:
            empty.append(v)
            continue
        rows.append({"group": v, **st.model_dump(exclude={"average_confidence"})})
    rows.sort(key=lambda r: (r["defect_rate"] is None, -(r["defect_rate"] or 0)))
    if any(not r["sample_size_ok"] for r in rows):
        warnings.append(f"Some groups have fewer than {ctx.settings.min_sample_size} inspections; "
                        "treat their rates as indicative only.")
    data = {"period": p.as_dict(), "group_by": a.group_by,
            "filters": {"product_type": product, "line_id": a.line_id},
            "threshold": ctx.settings.defect_rate_threshold,
            "groups": rows, "groups_without_data": empty}
    return _ok(data, warnings)


def query_inspections(ctx: ToolContext, a: InspectionsArgs) -> dict:
    p, product = ctx.period(a.period), normalize_product(a.product_type)
    defect = normalize_defect_type(a.defect_type)
    client_side = bool(a.status or defect or a.needs_review is not None)
    fetch_limit = BACKEND_ROW_CAP if client_side else a.limit
    raw = ctx.client.query_inspections(from_=p.from_iso, to=p.to_iso, product_type=product,
                                       line_id=a.line_id, limit=fetch_limit)
    rows = [Inspection.model_validate(r) for r in _rows(raw, "inspections")]
    fetched = len(rows)
    if a.status:
        rows = [r for r in rows if r.status == a.status]
    if defect:
        rows = [r for r in rows if (r.defect_type or "").lower() == defect]
    if a.needs_review is not None:
        rows = [r for r in rows if r.needs_review is a.needs_review]
    out = rows[: a.limit]
    warnings = []
    if fetched >= fetch_limit:
        warnings.append(f"Backend returned its row limit ({fetch_limit}); older matching rows may be missing. "
                        "Use get_inspection_stats for exact counts.")
    if not out:
        warnings.append("No inspections match these filters.")
        warnings += ctx.product_hint(product, 0)
    data = {"period": p.as_dict(), "filters": {"product_type": product, "line_id": a.line_id, "status": a.status,
                                                "defect_type": defect, "needs_review": a.needs_review},
            "returned": len(out), "matched_in_fetched_rows": len(rows),
            "inspections": [_compact(r) for r in out]}
    return _ok(data, warnings)


def get_defect_breakdown(ctx: ToolContext, a: BreakdownArgs) -> dict:
    p, product = ctx.period(a.period), normalize_product(a.product_type)
    warnings: list[str] = []
    if product is None and a.line_id is None:
        rows = _rows(ctx.client.defects_by_type(from_=p.from_iso, to=p.to_iso), "defects_by_type")
        counts = Counter({(_clean(r.get("defect_type")) or "unspecified"): int(r.get("count") or 0) for r in rows})
        exact = True
    else:
        raw = ctx.client.query_inspections(from_=p.from_iso, to=p.to_iso, product_type=product,
                                           line_id=a.line_id, limit=BACKEND_ROW_CAP)
        insp = [Inspection.model_validate(r) for r in _rows(raw, "inspections")]
        counts = Counter((_clean(i.defect_type) or "unspecified") for i in insp if i.status == "defective")
        exact = len(insp) < BACKEND_ROW_CAP
        if not exact:
            warnings.append("Period holds more than 500 inspections; counts cover only the newest 500 (not exact).")
    total = sum(counts.values())
    by_type = [{"defect_type": k, "count": v, "share_percent": round(v / total * 100, 1)}
               for k, v in counts.most_common()]
    if not total:
        warnings.append("No defective inspections in this period for these filters.")
        warnings += ctx.product_hint(product, 0)
    data = {"period": p.as_dict(), "filters": {"product_type": product, "line_id": a.line_id},
            "exact": exact, "total_defective": total, "by_type": by_type}
    return _ok(data, warnings)


def get_current_batch(ctx: ToolContext, a: LineArgs) -> dict:
    raw = ctx.client.current_batch(a.line_id)
    batch = raw.get("batch")
    s = ctx.settings
    rule = {"min_inspections": s.min_sample_size, "threshold": s.defect_rate_threshold,
            "comparison": "defect_rate > threshold", "repeat_window_minutes": ALERT_REPEAT_WINDOW_MIN}
    if not batch:
        return _ok({"batch": None, "line_id": a.line_id, "backend_alert_rule": rule}, ["No open batch."])
    total, good, defective = int(raw.get("total") or 0), int(raw.get("good") or 0), int(raw.get("defective") or 0)
    st = StatsResult.from_counts(total, good, defective, None, s)
    keep = ("id", "name", "product_type", "line_id", "started_at", "status")
    data = {"batch": {k: _clean(batch[k]) for k in keep if k in batch}, **st.model_dump(exclude={"average_confidence"}),
            "backend_alert_rule": rule}
    return _ok(data, _sample_warnings(total, s))


def get_alerts(ctx: ToolContext, a: AlertsArgs) -> dict:
    alerts = [Alert.model_validate(x) for x in _rows(ctx.client.alerts(a.unread_only), "alerts")]
    if a.type:
        alerts = [x for x in alerts if x.type == a.type]
    alerts.sort(key=lambda x: x.created_at or "", reverse=True)
    out = [{**x.model_dump(), "message": _clean(x.message)} for x in alerts[: a.limit]]
    data = {"total_matching": len(alerts), "returned": len(out),
            "by_type": dict(Counter(x.type for x in alerts)), "alerts": out}
    warnings = []
    if len(alerts) > a.limit:
        warnings.append("More alerts exist than returned; raise limit or filter by type.")
    warnings.append(f"The backend repeats a defect_rate alert for the same batch every >= {ALERT_REPEAT_WINDOW_MIN} "
                    "minutes while the rate stays high; group them instead of listing each as a new incident.")
    return _ok(data, warnings)


def get_needs_review(ctx: ToolContext, a: NeedsReviewArgs) -> dict:
    raw = ctx.client.needs_review(limit=a.limit, offset=a.offset)
    rows = [Inspection.model_validate(r) for r in _rows(raw, "inspections")]
    out = [{**_compact(r), "image_url": r.image_url} for r in rows]
    data = {"returned": len(out), "offset": a.offset, "has_more": len(out) == a.limit, "inspections": out}
    return _ok(data, ["The backend has no 'reviewed' state: needs_review stays true forever, so this list "
                      "includes items humans may already have handled."])


def get_business_summary(ctx: ToolContext, a: PeriodArgs) -> dict:
    p = ctx.period(a.period)
    raw = ctx.client.summary(from_=p.from_iso, to=p.to_iso)
    keys = ("total_production", "total_waste", "waste_percent", "costs", "revenue", "net_profit")
    vals = {k: round(float(raw.get(k) or 0), 2) for k in keys}
    margin = round(vals["net_profit"] / vals["revenue"] * 100, 2) if vals["revenue"] > 0 else None
    warnings = ["Production/waste quantities are entered manually (units unspecified) and are not linked "
                "to inspection counts; do not mix the two."]
    if not any(vals[k] for k in ("total_production", "total_waste", "costs", "revenue")):
        warnings.append("No production/waste/cost/revenue records in this period.")
    return _ok({"period": p.as_dict(), **vals, "margin_percent": margin}, warnings)


def get_trends(ctx: ToolContext, a: TrendsArgs) -> dict:
    rows = []
    for r in _rows(ctx.client.trends(a.days), "trends"):
        prod, waste = float(r.get("production") or 0), float(r.get("waste") or 0)
        rows.append({"date": r.get("date"), "production": prod, "waste": waste,
                     "waste_percent": round(waste / prod * 100, 2) if prod > 0 else None,
                     "profit": round(float(r.get("profit") or 0), 2)})
    return _ok({"days": a.days, "trends": rows},
               ["Dates are UTC days (not Cairo days). Days without records show zeros."])


# --------------------------------------------------------------- registry -----------

@dataclass(frozen=True)
class ToolSpec:
    name: str
    description: str
    args_model: type[BaseModel]
    func: Callable[[ToolContext, Any], dict]


SPECS: tuple[ToolSpec, ...] = (
    ToolSpec("get_overview",
             "Compact system snapshot: all-time inspection totals, row counts, the 5 latest alerts and the open batch. "
             "Use for 'how is the system doing in general'. Example: get_overview(). "
             "Constraint: totals are ALL-TIME; for a period use get_inspection_stats.",
             EmptyArgs, get_overview),
    ToolSpec("get_catalog",
             "List the product types, line ids, defect types, size categories and model versions that exist in recent "
             "data. Call this when you are unsure which products or lines exist. Example: get_catalog().",
             EmptyArgs, get_catalog),
    ToolSpec("get_inspection_stats",
             "Exact inspection counts (total/good/defective), defect rate, average model confidence and whether the "
             "rate is above the alert threshold, for a period and optional product/line. "
             "Example: get_inspection_stats(period='today', product_type='tomato', line_id=2). "
             "Constraints: defect_rate is null when total is 0; read the warnings about small samples.",
             StatsArgs, get_inspection_stats),
    ToolSpec("compare_defect_rates",
             "Rank lines or products by defect rate for a period, worst first. "
             "Example: compare_defect_rates(period='last_7d', group_by='line_id'). "
             "Constraints: cannot group by a field you also filter on; at most 12 groups.",
             CompareArgs, compare_defect_rates),
    ToolSpec("get_defect_breakdown",
             "Count defective inspections by defect type with shares. Exact when no product/line filter is given. "
             "Example: get_defect_breakdown(period='yesterday', product_type='طماطم').",
             BreakdownArgs, get_defect_breakdown),
    ToolSpec("query_inspections",
             "List individual inspections (newest first) with optional filters on product, line, status, defect type "
             "or needs_review. Use only when you need example rows; for counts use get_inspection_stats. "
             "Example: query_inspections(period='today', status='defective', line_id=1, limit=10). "
             "Constraints: max 100 rows returned; filters on status/defect_type/needs_review apply to the newest 500.",
             InspectionsArgs, query_inspections),
    ToolSpec("get_current_batch",
             "Live stats of the open batch on a line (total, good, defective, defect rate) and the backend's alert rule. "
             "Example: get_current_batch(line_id=1). Constraint: returns batch=null when no batch is open.",
             LineArgs, get_current_batch),
    ToolSpec("get_alerts",
             "Alerts raised by the backend (defect_rate and needs_review), newest first, with counts by type. "
             "Example: get_alerts(unread_only=true, type='defect_rate', limit=10). "
             "Constraint: repeated alerts for one batch are the same incident.",
             AlertsArgs, get_alerts),
    ToolSpec("get_needs_review",
             "Inspections the vision model flagged for manual review, newest first, with image URLs. "
             "Example: get_needs_review(limit=20, offset=0). "
             "Constraint: the backend cannot tell which were already reviewed.",
             NeedsReviewArgs, get_needs_review),
    ToolSpec("get_business_summary",
             "Production, waste, costs, revenue, net profit and margin for a period. "
             "Example: get_business_summary(period='this_month'). "
             "Constraint: units are unspecified and not linked to inspection counts.",
             PeriodArgs, get_business_summary),
    ToolSpec("get_trends",
             "Daily production, waste, waste percent and profit for the last N UTC days. "
             "Example: get_trends(days=14). Constraint: 1-365 days.",
             TrendsArgs, get_trends),
)


class ToolRegistry:
    """Validates arguments, runs a tool, converts every failure into a structured result."""

    def __init__(self, client: FreshGuardClient, settings: Settings | None = None, *,
                 now_fn: Callable[[], datetime] | None = None, mono_fn: Callable[[], float] | None = None):
        self.settings = settings or client.settings
        kwargs: dict[str, Any] = {}
        if now_fn:
            kwargs["now_fn"] = now_fn
        if mono_fn:
            kwargs["mono_fn"] = mono_fn
        self.ctx = ToolContext(client=client, settings=self.settings, **kwargs)
        self.specs = {s.name: s for s in SPECS}

    def call(self, name: str, args: dict | None = None) -> dict:
        spec = self.specs.get(name)
        if spec is None:
            return _fail("unknown_tool", f"no tool named '{name}'", available=sorted(self.specs))
        try:
            parsed = spec.args_model.model_validate(args or {})
        except ValidationError as exc:
            details = [{"field": ".".join(map(str, e["loc"])) or "(root)", "problem": e["msg"]} for e in exc.errors()]
            return _fail("invalid_arguments", "the arguments do not match the tool schema", details=details)

        started = time.perf_counter()
        try:
            result = spec.func(self.ctx, parsed)
        except ValidationError:
            log.exception("backend response did not match expected shape (%s)", name)
            result = _fail("unexpected_backend_response", "the backend returned data in an unexpected shape")
        except ValueError as exc:
            result = _fail("invalid_argument", str(exc))
        except FreshGuardAPIError as exc:
            result = _fail("backend_error", exc.message, status=exc.status, retryable=exc.retryable)
        except FreshGuardUnavailable as exc:
            result = _fail("backend_unreachable", str(exc), retryable=True)
        except Exception:  # noqa: BLE001 - last line of defence, the LLM must get a clean result
            log.exception("tool %s crashed", name)
            result = _fail("internal_error", "the tool failed unexpectedly")
        log.info("tool=%s ok=%s ms=%.0f", name, result["ok"], (time.perf_counter() - started) * 1000)
        return result

    def schemas(self, fmt: str = "anthropic") -> list[dict]:
        out = []
        for s in self.specs.values():
            schema = s.args_model.model_json_schema()
            schema.pop("title", None)
            if fmt == "openai":
                out.append({"type": "function", "function": {"name": s.name, "description": s.description,
                                                              "parameters": schema}})
            elif fmt == "anthropic":
                out.append({"name": s.name, "description": s.description, "input_schema": schema})
            else:
                raise ValueError("fmt must be 'anthropic' or 'openai'")
        return out

    def to_langchain_tools(self) -> list:
        """LangChain/LangGraph wrappers (requires langchain-core). Returns JSON strings."""
        from langchain_core.tools import StructuredTool

        tools = []
        for s in self.specs.values():
            def _run(_tool: str = s.name, **kwargs: Any) -> str:
                return json.dumps(self.call(_tool, kwargs), ensure_ascii=False, default=str)
            tools.append(StructuredTool.from_function(func=_run, name=s.name, description=s.description,
                                                      args_schema=s.args_model))
        return tools
