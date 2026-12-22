"""Numeric grounding: every figure in an answer must come from a tool result.

Rules (documented trade-offs):
  * A number is verified if it matches a number in the tool results, tool arguments or the user's
    question, after rounding or truncation to the decimals the answer used (12.31 -> "12.3", "12").
  * Fractions and percentages are interchangeable (0.2 <-> 20).
  * Derived figures are accepted only as (a) the gap between two values of the same field, e.g. two
    products' rates, or (b) points above/below the alert threshold. They are reported separately.
  * Integers 0-10 without a % sign are treated as counting words ("3 products", "line 2").
  * Dates, times and list markers are ignored.
Extra policy checks: missing small-sample caveat, and first-person claims of write actions.
"""
from __future__ import annotations

import math
import re
from collections import defaultdict
from dataclasses import dataclass, field
from typing import Any, Iterable

_AR_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")
_DATE = re.compile(r"\d{4}-\d{2}-\d{2}(?:[T ]\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?Z?)?")
_TIME = re.compile(r"\b\d{1,2}:\d{2}(?::\d{2})?\b")
_LIST_MARK = re.compile(r"(?m)^\s*\d+[.)]\s")
_NUM = re.compile(r"(?<![\w.])(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?")
_PCT = re.compile(r"\s*(%|٪|percent|per cent|بالمئة|بالمية|في المية|في المائة)", re.I)
_CAVEAT = re.compile(r"sample|indicative|not reliable|unreliable|small number|عينة|عينه|صغير|قليل|مش موثوق|غير موثوق|محدود", re.I)
_WRITE_CLAIM = re.compile(
    r"\bI(?:'ve| have)?\s+(?:marked|updated|deleted|recorded|logged|changed|reset|added)\b|(?:قمت|عملت)\s+ب?(?:تحديث|تسجيل|حذف|تعديل|تغيير)", re.I)


@dataclass
class Mention:
    raw: str
    value: float
    decimals: int
    percent: bool


@dataclass
class ValidationResult:
    ok: bool
    checked: int = 0
    unverified: list[str] = field(default_factory=list)
    derived: list[str] = field(default_factory=list)
    issues: list[str] = field(default_factory=list)

    def as_dict(self) -> dict:
        return {"ok": self.ok, "checked": self.checked, "unverified": self.unverified,
                "derived": self.derived, "issues": self.issues}


def _clean(text: str, strip_dates: bool = True) -> str:
    t = text.translate(_AR_DIGITS).replace("٫", ".").replace("٬", "")
    if strip_dates:
        t = _LIST_MARK.sub(" ", _TIME.sub(" ", _DATE.sub(" ", t)))
    return t


def extract_mentions(text: str) -> list[Mention]:
    t = _clean(text)
    out = []
    for m in _NUM.finditer(t):
        whole, frac = m.group(1).replace(",", ""), m.group(2)
        raw = m.group(0)
        out.append(Mention(raw, float(f"{whole}.{frac}" if frac else whole), len(frac or ""), bool(_PCT.match(t, m.end()))))
    return out


def _numbers_in_text(text: str) -> list[float]:
    t = _clean(text).replace("_", " ")
    return [float(f"{m.group(1).replace(',', '')}.{m.group(2)}" if m.group(2) else m.group(1).replace(",", "")) for m in _NUM.finditer(t)]


def collect_numbers(obj: Any) -> set[float]:
    nums: set[float] = set()

    def walk(x: Any) -> None:
        if isinstance(x, bool) or x is None:
            return
        if isinstance(x, (int, float)):
            if math.isfinite(x):
                nums.add(float(x))
        elif isinstance(x, str):
            nums.update(_numbers_in_text(x))
        elif isinstance(x, dict):
            for v in x.values():
                walk(v)
        elif isinstance(x, (list, tuple)):
            nums.add(float(len(x)))
            for v in x:
                walk(v)

    walk(obj)
    return nums


def _numeric_fields(obj: Any) -> dict[str, list[float]]:
    out: dict[str, list[float]] = defaultdict(list)

    def walk(x: Any, key: str | None = None) -> None:
        if isinstance(x, bool) or x is None:
            return
        if isinstance(x, (int, float)):
            if key is not None and math.isfinite(x):
                out[key].append(float(x))
        elif isinstance(x, dict):
            for k, v in x.items():
                walk(v, k)
        elif isinstance(x, (list, tuple)):
            for v in x:
                walk(v, key)

    walk(obj)
    return out


def _expand(base: set[float], results: Any) -> tuple[set[float], set[float]]:
    """plain = evidence numbers (+ fraction/percent twins); derived = narrow, explainable differences."""
    plain = set(base)
    for v in base:
        if 0 < v <= 1:
            plain.add(v * 100)
        if 1 < v <= 100:
            plain.add(v / 100)
    fields = _numeric_fields(results)
    thr = {(v * 100 if v <= 1 else v) for v in fields.get("threshold", [])}
    derived: set[float] = set()
    for key, vals in fields.items():
        vals = vals[:30]
        for i, a in enumerate(vals):                  # gap between two values of the SAME field
            for b in vals[i + 1:]:
                derived.add(abs(a - b))
        if key in ("defect_rate", "defect_rate_percent", "rate", "share_percent", "waste_percent"):
            for v in vals:                            # points above / below the alert threshold
                pct = v * 100 if key.endswith("rate") and v <= 1 else v
                for t in thr:
                    derived.add(abs(pct - t))
    derived |= {d * 100 for d in derived if 0 < d <= 1}
    return plain, derived


def _close(e: float, m: float, d: int) -> bool:
    if abs(round(e, d) - m) < 1e-9:
        return True
    scale = 10 ** d
    return abs(math.trunc(e * scale) / scale - m) < 1e-9


def _matches(m: Mention, pool: Iterable[float]) -> bool:
    return any(_close(e, m.value, m.decimals) for e in pool)


def validate_answer(answer: str, evidence: list[dict], question: str = "") -> ValidationResult:
    """evidence: [{"tool": str, "args": dict, "result": dict}, ...]"""
    items = [{"args": e.get("args"), "result": e.get("result")} for e in evidence]
    base = collect_numbers(items)
    base.update(_numbers_in_text(question))
    plain, derived = _expand(base, [e.get("result") for e in evidence])

    res = ValidationResult(ok=True)
    for m in extract_mentions(answer):
        if m.decimals == 0 and m.value <= 10 and not m.percent:
            continue
        res.checked += 1
        if _matches(m, plain):
            continue
        if _matches(m, derived):
            res.derived.append(m.raw)
            continue
        res.unverified.append(m.raw + ("%" if m.percent else ""))
    if res.unverified:
        res.issues.append("unverified_numbers")

    small = any("Small sample" in w for e in evidence for w in (e.get("result") or {}).get("warnings", []))
    if small and not _CAVEAT.search(answer):
        res.issues.append("missing_sample_caveat")
    if _WRITE_CLAIM.search(answer):
        res.issues.append("claims_write_action")
    res.ok = not res.issues
    return res
