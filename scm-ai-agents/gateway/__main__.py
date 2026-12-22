"""python -m gateway  ->  dashboard + API on http://127.0.0.1:8000"""
import logging
import os

import uvicorn

from agent import AgentSettings
from freshguard_client import Settings

from .app import create_app


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    logging.getLogger("httpx").setLevel(logging.WARNING)   # one line per poll is too noisy
    s, a = Settings.from_env(), AgentSettings.from_env()
    host, port = os.environ.get("GATEWAY_HOST", "127.0.0.1"), int(os.environ.get("GATEWAY_PORT", "8000"))
    mode = a.resolved_mode
    print(f"FreshGuard gateway -> http://{host}:{port}   backend={s.base_url}   llm={mode}"
          + ("" if mode == "openai" else "  (OFFLINE DEMO: set OPENAI_API_KEY for real answers)"))
    uvicorn.run(create_app(s, agent_settings=a), host=host, port=port, log_level="warning")


if __name__ == "__main__":
    main()
