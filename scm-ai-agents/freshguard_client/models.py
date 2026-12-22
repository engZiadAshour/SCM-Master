"""Pydantic schemas: tool arguments (what the LLM may send) and backend row shapes."""
from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from .config import Settings

PERIOD_DESC = (
    "Time window in Cairo local time. One of: today, yesterday, last_24h, last_7d, last_30d, "
    "this_month, all_time, a date 'YYYY-MM-DD', or a range 'YYYY-MM-DD..YYYY-MM-DD'."
)
PRODUCT_DESC = "Product name, English or Arabic (e.g. 'tomato' or 'طماطم'). Matching is exact after normalisation."


class _Args(BaseModel):
    # Reject arguments the LLM invented instead of silently ignoring them.
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class EmptyArgs(_Args):
    pass


class StatsArgs(_Args):
    period: str = Field("today", description=PERIOD_DESC)
    product_type: str | None = Field(None, description=PRODUCT_DESC)
    line_id: int | None = Field(None, ge=1, description="Production line number (positive integer).")


class CompareArgs(_Args):
    period: str = Field("today", description=PERIOD_DESC)
    group_by: Literal["line_id", "product_type"] = Field(..., description="What to compare across.")
    product_type: str | None = Field(None, description="Optional filter when grouping by line_id. " + PRODUCT_DESC)
    line_id: int | None = Field(None, ge=1, description="Optional filter when grouping by product_type.")


class InspectionsArgs(_Args):
    period: str = Field("today", description=PERIOD_DESC)
    product_type: str | None = Field(None, description=PRODUCT_DESC)
    line_id: int | None = Field(None, ge=1)
    status: Literal["good", "defective"] | None = None
    defect_type: str | None = Field(None, description="Defect label as returned by get_catalog (e.g. rotten, mold, bruised). Clear Arabic terms are mapped; ambiguous ones are not.")
    needs_review: bool | None = Field(None, description="True = only inspections flagged for manual review.")
    limit: int = Field(20, ge=1, le=100, description="Rows to return (1-100).")


class BreakdownArgs(_Args):
    period: str = Field("today", description=PERIOD_DESC)
    product_type: str | None = Field(None, description=PRODUCT_DESC)
    line_id: int | None = Field(None, ge=1)


class LineArgs(_Args):
    line_id: int | None = Field(None, ge=1, description="Line number; omit for the most recently started open batch.")


class AlertsArgs(_Args):
    unread_only: bool = False
    type: Literal["defect_rate", "needs_review"] | None = Field(None, description="Filter by alert type.")
    limit: int = Field(20, ge=1, le=100)


class NeedsReviewArgs(_Args):
    limit: int = Field(20, ge=1, le=100)
    offset: int = Field(0, ge=0)


class PeriodArgs(_Args):
    period: str = Field("today", description=PERIOD_DESC)


class TrendsArgs(_Args):
    days: int = Field(7, ge=1, le=365, description="Number of recent UTC days (1-365).")


# ---- backend row shapes (parsed leniently: extra fields are ignored) ----------------

class _Row(BaseModel):
    model_config = ConfigDict(extra="ignore")


class Inspection(_Row):
    id: int
    batch_id: int | None = None
    product_type: str
    status: Literal["good", "defective"]
    confidence: float | None = None
    defect_type: str | None = None
    line_id: int | None = None
    image_path: str | None = None
    image_url: str | None = None
    captured_at: str
    size_category: str | None = None
    needs_review: bool = False
    model_version: str | None = None


class Alert(_Row):
    id: int
    batch_id: int | None = None
    type: str
    message: str
    defect_rate: float | None = None
    is_read: bool = False
    created_at: str | None = None


class StatsResult(BaseModel):
    """Inspection counts plus the fields the backend does not compute for us."""
    total: int
    good: int
    defective: int
    defect_rate: float | None
    defect_rate_percent: float | None
    average_confidence: float | None
    sample_size_ok: bool
    above_threshold: bool | None

    @classmethod
    def from_counts(cls, total: int, good: int, defective: int, avg_conf: float | None, s: Settings) -> "StatsResult":
        rate = defective / total if total else None
        ok = total >= s.min_sample_size
        return cls(
            total=total, good=good, defective=defective,
            defect_rate=round(rate, 4) if rate is not None else None,
            defect_rate_percent=round(rate * 100, 2) if rate is not None else None,
            average_confidence=round(avg_conf, 4) if avg_conf is not None else None,
            sample_size_ok=ok,
            # Same rule as the backend: strictly greater, and only with enough samples.
            above_threshold=(rate > s.defect_rate_threshold) if (rate is not None and ok) else None,
        )

    @classmethod
    def from_api(cls, raw: dict, s: Settings) -> "StatsResult":
        return cls.from_counts(
            int(raw.get("total") or 0), int(raw.get("good") or 0), int(raw.get("defective") or 0),
            raw.get("average_confidence"), s,
        )
