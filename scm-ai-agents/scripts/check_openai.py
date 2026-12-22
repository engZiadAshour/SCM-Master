"""Check your OpenAI key and the configured models (reads .env). Prints no secrets.

    python scripts/check_openai.py
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from agent.config import AgentSettings  # noqa: E402
from agent.diagnostics import check_openai  # noqa: E402


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    s = AgentSettings.from_env()
    print(f"mode={s.resolved_mode} | key={'set' if s.openai_api_key else 'MISSING'} | base_url={s.openai_base_url or 'default'}")
    print(f"configured: OPENAI_MODEL_FAST={s.model_fast}  OPENAI_MODEL_MAIN={s.model_main}\n")
    if not s.openai_api_key:
        print("Set OPENAI_API_KEY in .env first.")
        return 2
    r = check_openai(s)
    if r["list_error"]:
        print(f"models.list failed: {r['list_error']}\n")
    else:
        print("chat models visible to this key:\n  " + (", ".join(r["available"]) or "(none)") + "\n")
    bad = 0
    for c in r["checks"]:
        if c["ok"]:
            print(f"OK    [{c['role']}] {c['model']}  {c['ms']}ms  tokens {c['tokens']}")
        else:
            bad += 1
            print(f"FAIL  [{c['role']}] {c['model']}\n      {c['error']}")
            if c["hint"]:
                print(f"      -> {c['hint']}")
            if c["did_you_mean"]:
                print(f"      -> similar IDs on your account: {', '.join(c['did_you_mean'])}")
    print("\nAll good: restart the gateway." if not bad else "\nFix the FAIL lines using the hints above (usually OPENAI_MODEL_FAST / OPENAI_MODEL_MAIN or OPENAI_API_KEY in .env), then run this again.")
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())
