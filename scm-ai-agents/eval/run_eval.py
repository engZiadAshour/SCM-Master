"""Run the 40-question eval (20 Arabic, 20 English) against the agent.

    python eval/run_eval.py                # real backend + whatever LLM your .env selects
    python eval/run_eval.py --fake --mock  # offline plumbing check (in-process fake backend + mock LLM)

Checks per question: route, expected tools, no tools when none expected, every number verified,
reply language, no leaked prompt text, no error. MOCK results only prove the plumbing works.
"""
from __future__ import annotations

import argparse
import dataclasses
import json
import random
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import httpx  # noqa: E402

from agent import AgentSettings, build_agent  # noqa: E402
from agent.routing import arabic_ratio  # noqa: E402
from freshguard_client import FreshGuardClient, Settings, ToolRegistry  # noqa: E402
from freshguard_client.fake_backend import FakeBackend  # noqa: E402


def check(item: dict, r) -> list[str]:
    e, fails = item["expect"], []
    names = [t["name"] for t in r.tools]
    if r.error:
        fails.append(f"error: {r.error[:80]}")
    failed = [t["name"] for t in r.tools if not t["ok"]]
    if failed:
        fails.append(f"tool errors: {failed} (is the backend reachable?)")
    if r.route not in e["routes"]:
        fails.append(f"route {r.route} not in {e['routes']}")
    if e.get("no_tools") and names:
        fails.append(f"unexpected tools {names}")
    if e.get("tools_any") and not set(names) & set(e["tools_any"]):
        fails.append(f"none of {e['tools_any']} called (got {names})")
    if e.get("tools_all") and not set(e["tools_all"]) <= set(names):
        fails.append(f"missing tools {set(e['tools_all']) - set(names)}")
    if len(names) < e.get("min_tools", 0):
        fails.append(f"only {len(names)} tool calls (< {e['min_tools']})")
    if not r.verified:
        fails.append(f"unverified: {r.unverified}")
    ratio = arabic_ratio(r.answer)
    if item["lang"] == "ar" and ratio < 0.3:
        fails.append("answer is not Arabic")
    if item["lang"] == "en" and ratio > 0.15:
        fails.append("answer is not English")
    for bad in e.get("not_contains", []):
        if bad.lower() in r.answer.lower():
            fails.append(f"leaked '{bad}'")
    return fails


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser()
    ap.add_argument("--mock", action="store_true", help="use the offline mock LLM")
    ap.add_argument("--fake", action="store_true", help="use an in-process fake backend with seeded data")
    ap.add_argument("--lang", choices=["ar", "en"])
    ap.add_argument("--limit", type=int)
    ap.add_argument("--min-pass", type=float, default=0.85)
    ap.add_argument("--log", action="store_true", help="also write Q&A to the backend agent_logs")
    args = ap.parse_args()

    a_settings = AgentSettings.from_env()
    if args.mock:
        a_settings = dataclasses.replace(a_settings, llm_mode="mock")
    f_settings = Settings.from_env()
    if args.fake:
        fake, rng = FakeBackend(), random.Random(7)
        now = datetime.now(timezone.utc)
        for _ in range(400):
            fake.ingest(fake.generate(rng, now=now, anomaly=True))
        for k, v in (("production", 1000), ("waste", 40)):
            fake.records[k].append({"quantity": v, "recorded_at": now.strftime("%Y-%m-%dT%H:%M:%S.000Z")})
        fake.records["costs"].append({"amount": 500, "recorded_at": now.strftime("%Y-%m-%dT%H:%M:%S.000Z")})
        fake.records["revenue"].append({"amount": 900, "recorded_at": now.strftime("%Y-%m-%dT%H:%M:%S.000Z")})
        client = FreshGuardClient(f_settings, transport=httpx.MockTransport(fake.handle))
    else:
        client = FreshGuardClient(f_settings)
    agent = build_agent(ToolRegistry(client, f_settings), a_settings, log_to_backend=args.log)
    mode = a_settings.resolved_mode

    items = json.loads((ROOT / "eval" / "questions.json").read_text(encoding="utf-8"))
    if args.lang:
        items = [i for i in items if i["lang"] == args.lang]
    if args.limit:
        items = items[: args.limit]

    print(f"eval: {len(items)} questions | llm={mode} | backend={'fake' if args.fake else f_settings.base_url}")
    if mode == "mock":
        print("NOTE: mock LLM - this validates plumbing only, not answer quality.\n")
    rows, passed = [], 0
    tot = {"prompt": 0, "completion": 0, "cost": 0.0, "ms": 0}
    for item in items:
        r = agent.run(item["question"], item.get("history"))
        fails = check(item, r)
        passed += not fails
        tot["prompt"] += r.usage["prompt_tokens"]; tot["completion"] += r.usage["completion_tokens"]
        tot["cost"] += r.usage["cost_usd"]; tot["ms"] += r.latency_ms
        print(f"{'PASS' if not fails else 'FAIL'}  {item['id']:<22} {r.route:<13} {len(r.tools)} tools {r.latency_ms:>5}ms  {'; '.join(fails)}")
        rows.append({"id": item["id"], "pass": not fails, "fails": fails, "route": r.route, "tools": [t["name"] for t in r.tools],
                     "verified": r.verified, "latency_ms": r.latency_ms, "usage": r.usage, "answer": r.answer})
    rate = passed / len(items) if items else 0
    by_cat: dict[str, list[bool]] = {}
    for item, row in zip(items, rows):
        by_cat.setdefault(item["category"], []).append(row["pass"])
    print("\nby category: " + " | ".join(f"{c} {sum(v)}/{len(v)}" for c, v in by_cat.items()))
    print(f"passed {passed}/{len(items)} ({rate:.0%}) | avg {tot['ms'] // max(1, len(items))}ms | "
          f"{tot['prompt']}+{tot['completion']} tokens | ~${tot['cost']:.4f} total")
    out = ROOT / "eval" / "results" / f"{datetime.now().strftime('%Y%m%d-%H%M%S')}-{mode}.json"
    out.write_text(json.dumps({"mode": mode, "passed": passed, "total": len(items), "rows": rows}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"saved {out.relative_to(ROOT)}")
    return 0 if rate >= args.min_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
