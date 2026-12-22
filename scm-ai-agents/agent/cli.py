"""Interactive / one-shot CLI for the agent.

    python -m agent.cli                      # chat (uses OpenAI if OPENAI_API_KEY is set, else mock)
    python -m agent.cli -q "defect rate today?"
    python -m agent.cli --mock --no-log
"""
from __future__ import annotations

import argparse
import dataclasses
import json
import sys

from freshguard_client import FreshGuardClient, FreshGuardError, Settings, ToolRegistry

from . import AgentSettings, build_agent


def _print_result(r, verbose: bool) -> None:
    for t in r.tools:
        mark = "ok " if t["ok"] else "ERR"
        args = json.dumps(t["args"], ensure_ascii=False)
        print(f"   · {mark} {t['name']}({args}) {t['ms']}ms")
    print(f"\n{r.answer}\n")
    if r.route == "error":
        print(f"   error: {r.error}\n   hint:  {r.error_hint or '-'}\n")
    badge = "verified" if r.verified else "UNVERIFIED " + ",".join(r.unverified)
    u = r.usage
    print(f"[{r.route}/{r.language}] {badge}{' (repaired)' if r.repaired else ''} | "
          f"{u['prompt_tokens']}+{u['completion_tokens']} tokens | ~${u['cost_usd']:.4f} | {r.latency_ms}ms\n")


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description="FreshGuard agent CLI")
    ap.add_argument("-q", "--question", help="ask one question and exit")
    ap.add_argument("--mock", action="store_true", help="use the offline mock LLM (no API key)")
    ap.add_argument("--no-log", action="store_true", help="do not write the Q&A to the backend agent_logs")
    ap.add_argument("--json", action="store_true", help="print the full result as JSON")
    args = ap.parse_args(argv)

    a_settings = AgentSettings.from_env()
    if args.mock:
        a_settings = dataclasses.replace(a_settings, llm_mode="mock")
    f_settings = Settings.from_env()
    client = FreshGuardClient(f_settings)
    try:
        client.health()
    except FreshGuardError as exc:
        print(f"warning: backend check failed: {exc}", file=sys.stderr)
    agent = build_agent(ToolRegistry(client, f_settings), a_settings, log_to_backend=not args.no_log)
    mode = a_settings.resolved_mode
    print(f"FreshGuard agent | llm={mode}"
          + (f" ({a_settings.model_fast} / {a_settings.model_main})" if mode == "openai" else " (offline demo, answers are template-based)"))

    history: list[dict] = []

    def ask(q: str) -> None:
        r = agent.run(q, history)
        history.extend([{"role": "user", "content": q}, {"role": "assistant", "content": r.answer}])
        if args.json:
            print(json.dumps(r.as_dict(), ensure_ascii=False, indent=2))
        else:
            _print_result(r, False)

    if args.question:
        ask(args.question)
        return 0
    print("Type a question (Arabic or English). Empty line or Ctrl+C to exit.\n")
    while True:
        try:
            q = input("you> ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return 0
        if not q:
            return 0
        ask(q)


if __name__ == "__main__":
    raise SystemExit(main())
