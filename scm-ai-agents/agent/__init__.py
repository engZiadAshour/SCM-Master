from freshguard_client import FreshGuardClient, Settings, ToolRegistry

from .config import AgentSettings
from .graph import AgentResult, FreshGuardAgent
from .llm import LLMError, MockLLM, OpenAIChat, build_llm
from .memory import SessionStore


def build_agent(registry: ToolRegistry, settings: AgentSettings | None = None, **kw) -> FreshGuardAgent:
    settings = settings or AgentSettings.from_env()
    return FreshGuardAgent(registry, build_llm(settings), settings, **kw)


__all__ = ["AgentSettings", "FreshGuardAgent", "AgentResult", "build_agent", "SessionStore",
           "MockLLM", "OpenAIChat", "LLMError", "build_llm"]
