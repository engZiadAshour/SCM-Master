from types import SimpleNamespace

import pytest

from agent import AgentSettings
from agent.llm import LLMError, LLMResponse, OpenAIChat, Usage, build_llm, MockLLM


def fake_sdk(monkeypatch, *, raises=None, tool_calls=None, content="hi"):
    seen = {}

    class Completions:
        def create(self, **kw):
            seen["request"] = kw
            if raises:
                raise raises
            msg = SimpleNamespace(content=content, tool_calls=tool_calls)
            return SimpleNamespace(choices=[SimpleNamespace(message=msg)], usage=SimpleNamespace(prompt_tokens=100, completion_tokens=20))

    class Client:
        def __init__(self, **kw):
            seen["init"] = kw
            self.chat = SimpleNamespace(completions=Completions())

    monkeypatch.setattr("openai.OpenAI", Client)
    return seen


def tc(id_, name, args):
    return SimpleNamespace(id=id_, function=SimpleNamespace(name=name, arguments=args))


S = AgentSettings(openai_api_key="sk-test", model_fast="fast-m", model_main="main-m")


def test_request_shape_and_model_roles(monkeypatch):
    seen = fake_sdk(monkeypatch)
    llm = OpenAIChat(S)
    llm.chat(role="main", messages=[{"role": "user", "content": "x"}], tools=[{"type": "function"}])
    req = seen["request"]
    assert req["model"] == "main-m" and req["tool_choice"] == "auto" and req["max_completion_tokens"] == S.max_output_tokens
    assert "response_format" not in req and "max_tokens" not in req and "temperature" not in req
    llm.chat(role="fast", messages=[], json_mode=True)
    assert seen["request"]["model"] == "fast-m" and seen["request"]["response_format"] == {"type": "json_object"}
    assert "tools" not in seen["request"] and seen["init"]["api_key"] == "sk-test"


def test_tool_calls_usage_and_invalid_json(monkeypatch):
    fake_sdk(monkeypatch, content=None, tool_calls=[tc("a", "get_inspection_stats", '{"period": "today"}'),
                                                    tc("b", "get_alerts", "{oops"), tc("c", "get_trends", "[1]")])
    r = OpenAIChat(S).chat(role="main", messages=[], tools=[{}])
    assert [(c.id, c.arguments, c.invalid_json) for c in r.tool_calls] == [
        ("a", {"period": "today"}, False), ("b", {}, True), ("c", {}, True)]
    assert (r.prompt_tokens, r.completion_tokens, r.model) == (100, 20, "main-m")


def test_sdk_errors_become_llm_error(monkeypatch):
    fake_sdk(monkeypatch, raises=RuntimeError("rate limited"))
    with pytest.raises(LLMError, match="rate limited"):
        OpenAIChat(S).chat(role="main", messages=[])


def test_missing_key_and_mode_selection():
    with pytest.raises(LLMError, match="OPENAI_API_KEY"):
        OpenAIChat(AgentSettings())
    assert isinstance(build_llm(AgentSettings()), MockLLM)                       # auto without a key -> offline demo
    assert AgentSettings(openai_api_key="k").resolved_mode == "openai"
    assert AgentSettings(llm_mode="mock", openai_api_key="k").resolved_mode == "mock"
    with pytest.raises(LLMError):
        build_llm(AgentSettings(llm_mode="bogus"))


def test_usage_cost_uses_role_prices():
    u = Usage()
    u.add(LLMResponse("x", [], 1_000_000, 100_000), "main", S)    # 2.00 + 1.00
    u.add(LLMResponse("x", [], 1_000_000, 100_000), "fast", S)    # 0.10 + 0.05
    assert round(u.cost_usd, 4) == 3.15 and u.calls == 2 and u.as_dict()["prompt_tokens"] == 2_000_000


# ------------------------------------------------------------ diagnostics & error hints
from agent.diagnostics import check_openai
from agent.llm import error_hint, redact


def test_redact_removes_keys_even_masked_ones():
    assert "sk-proj" not in redact("Incorrect API key provided: sk-proj-abcd****wxyz. Visit ...")
    assert redact("Authorization: Bearer abcdefghijklmnop") == "Authorization: sk-***"


@pytest.mark.parametrize("msg, word", [
    ("NotFoundError: Error code: 404 - model_not_found", "model name"),
    ("AuthenticationError: 401 Incorrect API key provided", "API key"),
    ("RateLimitError: 429 insufficient_quota", "credit"),
    ("PermissionDeniedError: 403", "no access"),
    ("RateLimitError: 429 Too Many Requests", "rate limit"),
    ("BadRequestError: Unsupported parameter: 'x'", "parameter"),
    ("APIConnectionError: Connection error.", "reach OpenAI"),
])
def test_error_hints(msg, word):
    assert word in error_hint(msg)
    assert error_hint("something unrelated") is None


def test_sdk_error_message_is_redacted_and_hinted(monkeypatch):
    fake_sdk(monkeypatch, raises=RuntimeError("401 Incorrect API key provided: sk-proj-abcdef123456"))
    with pytest.raises(LLMError) as e:
        OpenAIChat(S).chat(role="main", messages=[])
    assert "sk-proj" not in str(e.value) and "API key" in error_hint(str(e.value))


def test_check_openai_reports_wrong_model_with_suggestions():
    class Models:
        def list(self):
            return [SimpleNamespace(id=i) for i in ("gpt-5-mini", "gpt-5", "text-embedding-3-small")]

    class Completions:
        def create(self, **kw):
            if kw["model"] != "gpt-5-mini":
                raise RuntimeError("Error code: 404 - model_not_found: The model `%s` does not exist" % kw["model"])
            return SimpleNamespace(usage=SimpleNamespace(prompt_tokens=9, completion_tokens=3))

    client = SimpleNamespace(models=Models(), chat=SimpleNamespace(completions=Completions()))
    r = check_openai(AgentSettings(openai_api_key="k", model_fast="gpt-5-mini", model_main="gpt-5-minii"), client)
    assert r["available"] == ["gpt-5", "gpt-5-mini"]
    fast, main = r["checks"]
    assert fast["ok"] and fast["tokens"] == "9+3"
    assert not main["ok"] and "model name" in main["hint"] and "gpt-5-mini" in main["did_you_mean"]


def test_empty_base_url_env_does_not_override_default(monkeypatch):
    seen = fake_sdk(monkeypatch)
    monkeypatch.setenv("OPENAI_BASE_URL", "")
    OpenAIChat(AgentSettings(openai_api_key="sk-test"))
    assert seen["init"]["base_url"] == "https://api.openai.com/v1"

    monkeypatch.setenv("OPENAI_API_KEY", "sk-env")
    monkeypatch.setenv("OPENAI_BASE_URL", "   ")
    s = AgentSettings.from_env()
    assert s.openai_base_url is None and "OPENAI_BASE_URL" not in __import__("os").environ


def test_tools_retry_with_reasoning_effort_none_and_cache(monkeypatch):
    calls = []

    class Completions:
        def create(self, **kw):
            calls.append(kw)
            if "tools" in kw and kw.get("reasoning_effort") != "none":
                raise RuntimeError("BadRequestError: Function tools with reasoning_effort are not supported. Set reasoning_effort to 'none'.")
            msg = SimpleNamespace(content="ok", tool_calls=None)
            return SimpleNamespace(choices=[SimpleNamespace(message=msg)], usage=SimpleNamespace(prompt_tokens=5, completion_tokens=2))

    class Client:
        def __init__(self, **kw):
            self.chat = SimpleNamespace(completions=Completions())
            self.models = SimpleNamespace(list=lambda: [])

    monkeypatch.setattr("openai.OpenAI", Client)
    llm = OpenAIChat(S)
    llm.chat(role="main", messages=[{"role": "user", "content": "hi"}], tools=[{"type": "function"}])
    llm.chat(role="main", messages=[{"role": "user", "content": "again"}], tools=[{"type": "function"}])
    # First call retried with reasoning_effort='none'; second call used cached setting directly (3 total calls).
    assert [c.get("reasoning_effort") for c in calls] == [None, "none", "none"]

    calls.clear()
    r = check_openai(AgentSettings(openai_api_key="k", model_fast="fast-m", model_main="main-m"), Client())
    assert all(c["ok"] for c in r["checks"])
    assert any(c.get("reasoning_effort") == "none" for c in calls)
