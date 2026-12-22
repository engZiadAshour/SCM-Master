"""Run every tool against the REAL backend and print a one-line verdict each.

Usage (backend running, ideally with `npm run simulate:cv` feeding data):
    python scripts/smoke_test.py
    python scripts/smoke_test.py --write-log   # also exercises the one write (agent_logs)
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from freshguard_client import FreshGuardAPIError, FreshGuardClient, FreshGuardUnavailable, Settings, ToolRegistry  # noqa: E402

CALLS = [
    ("get_overview", {}),
    ("get_catalog", {}),
    ("get_inspection_stats", {"period": "today"}),
    ("get_inspection_stats", {"period": "last_7d", "product_type": "طماطم"}),
    ("compare_defect_rates", {"period": "today", "group_by": "line_id"}),
    ("compare_defect_rates", {"period": "today", "group_by": "product_type"}),
    ("get_defect_breakdown", {"period": "today"}),
    ("query_inspections", {"period": "today", "status": "defective", "limit": 5}),
    ("get_current_batch", {}),
    ("get_alerts", {"limit": 5}),
    ("get_needs_review", {"limit": 5}),
    ("get_business_summary", {"period": "this_month"}),
    ("get_trends", {"days": 7}),
    # negative checks: these must fail cleanly, never crash
    ("get_inspection_stats", {"period": "next week"}),
    ("get_inspection_stats", {"line_id": 0}),
]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--write-log", action="store_true", help="also POST one test entry to agent_logs")
    ap.add_argument("-v", "--verbose", action="store_true", help="print full JSON results")
    args = ap.parse_args()

    settings = Settings.from_env()
    client = FreshGuardClient(settings)
    registry = ToolRegistry(client, settings)
    print(f"backend: {settings.base_url}   timezone: {settings.timezone}")
    try:
        health = client.health()
    except FreshGuardUnavailable as exc:
        print(f"FAIL cannot reach backend: {exc}")
        return 2
    except FreshGuardAPIError as exc:
        print(f"FAIL /health did not answer like FreshGuard: {exc.message}")
        return 2
    if not isinstance(health, dict) or health.get("status") != "ok":
        print(f"FAIL unexpected /health payload: {health}")
        return 2
    print("health:", json.dumps(health, ensure_ascii=False))

    failures = 0
    for name, call_args in CALLS:
        result = registry.call(name, call_args)
        expected_fail = name.startswith("get_inspection_stats") and ("next week" in json.dumps(call_args) or call_args.get("line_id") == 0)
        good = (not result["ok"]) if expected_fail else result["ok"]
        failures += 0 if good else 1
        note = (result.get("error", {}).get("code") if not result["ok"] else f"{len(result['warnings'])} warning(s)")
        print(f"{'PASS' if good else 'FAIL'}  {name:<22} {json.dumps(call_args, ensure_ascii=False):<60} {note}")
        if args.verbose or not good:
            print(json.dumps(result, ensure_ascii=False, indent=2))

    if args.write_log:
        print("log_interaction ->", client.log_interaction("smoke test question", "smoke test answer"))
    print(f"\n{len(CALLS) - failures}/{len(CALLS)} checks passed")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
