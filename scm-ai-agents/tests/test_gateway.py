import json
import threading
import time
from contextlib import contextmanager
from datetime import datetime, timezone
from types import SimpleNamespace

import httpx
import pytest
import uvicorn

from agent import AgentSettings, FreshGuardAgent, MockLLM
from freshguard_client import FreshGuardClient, Settings, ToolRegistry
from gateway.app import chunk_text, create_app
from gateway.events import EventBus
from gateway.poller import Poller
from tests.conftest import NOW, make_inspection

TODAY = "2026-12-06T08:00:00.%03dZ"


def seed(backend, n_good, n_bad, product="tomato", line=1, start=0):
    i0 = len(backend.inspections) + 1
    for k in range(n_good + n_bad):
        bad = k >= n_good
        backend.inspections.append(make_inspection(i0 + k, product, "defective" if bad else "good", "rotten" if bad else None,
                                                   line, TODAY % (start + k)))


@pytest.fixture
def poller(backend, settings):
    client = FreshGuardClient(settings, transport=httpx.MockTransport(backend.handle))
    return Poller(client, settings, EventBus(), alerts_every=0, now_fn=lambda: NOW)


def names(events):
    return [e[0] for e in events]


# --------------------------------------------------------------------- poller
def test_first_poll_builds_state_and_snapshot(poller, backend):
    seed(backend, 40, 20, "tomato", 1)
    seed(backend, 60, 0, "apple", 2, start=100)
    ev = poller.poll_once()
    k = poller.state["kpis"]
    assert (k["total"], k["defective"], k["defect_rate"]) == (120, 20, 0.1667)
    assert k["sample_ok"] and not k["above_threshold"]
    assert [p["key"] for p in poller.state["by_product"]] == ["tomato", "apple"]      # worst first
    assert poller.state["by_product"][0]["above"] is True and poller.state["by_product"][1]["above"] is False
    assert [l["key"] for l in poller.state["by_line"]] == ["1", "2"]
    assert poller.state["by_defect"] == [{"key": "rotten", "count": 20, "share": 1.0}]
    assert len(poller.snapshot()["feed"]) == 50 and poller.state["series"][0]["n"] == 120
    assert "state" in names(ev) and "backend" in names(ev) and "feed" not in names(ev)


def test_new_rows_become_feed_events_without_double_counting(poller, backend):
    seed(backend, 50, 10)
    poller.poll_once()
    for k, bad in enumerate((True, False, False)):
        backend.inspections.append(make_inspection(900 + k, "apple", "defective" if bad else "good", "mold" if bad else None, 3,
                                                   f"2026-12-06T09:00:0{k}.000Z"))
    ev = dict(poller.poll_once())
    assert [r["id"] for r in ev["feed"]] == [902, 901, 900]                    # newest first
    assert poller.state["kpis"]["total"] == 63 and poller.state["kpis"]["defective"] == 11
    assert "mold" in [d["key"] for d in poller.state["by_defect"]] and poller.state["by_line"][-1]["key"] == "3"
    assert "feed" not in dict(poller.poll_once())                               # nothing new -> nothing emitted


def test_rows_sharing_the_cursor_timestamp_are_not_repeated(poller, backend):
    seed(backend, 5, 0)
    poller.poll_once()
    backend.inspections.append(make_inspection(500, "tomato", "good", None, 1, backend.inspections[-1]["captured_at"]))
    first = dict(poller.poll_once())
    assert [r["id"] for r in first["feed"]] == [500]
    assert "feed" not in dict(poller.poll_once())


def test_reconcile_replaces_drifted_counters(backend, settings):
    seed(backend, 10, 0)
    client = FreshGuardClient(settings, transport=httpx.MockTransport(backend.handle))
    p = Poller(client, settings, EventBus(), reconcile_every=0, alerts_every=0, now_fn=lambda: NOW)
    p.poll_once()
    p.total += 99                         # simulate drift
    p.poll_once()
    assert p.state["kpis"]["total"] == 10


def test_burst_larger_than_a_page_forces_resync(poller, backend):
    seed(backend, 5, 0)
    poller.poll_once()
    for k in range(205):
        backend.inspections.append(make_inspection(1000 + k, "apple", "good", None, 1, f"2026-12-06T09:{k // 60:02d}:{k % 60:02d}.000Z"))
    poller.poll_once()
    assert poller._force_recon is True
    poller.poll_once()
    assert poller.state["kpis"]["total"] == 210


def test_backend_outage_and_recovery(poller, backend):
    seed(backend, 5, 0)
    poller.poll_once()
    backend.fail_with = (500, {"error": "db locked"})
    ev = dict(poller.poll_once())
    assert ev["backend"]["ok"] is False and poller.state["backend"]["ok"] is False
    assert poller.state["kpis"]["total"] == 5                                   # last good data is kept
    backend.fail_with = None
    ev = dict(poller.poll_once())
    assert ev["backend"]["ok"] is True and poller.state["backend"]["ok"] is True


def test_alert_events_and_unread_count(poller, backend):
    seed(backend, 5, 0)
    backend.alerts.append({"id": 1, "batch_id": 1, "type": "needs_review", "message": "old", "defect_rate": None, "is_read": 0, "created_at": "2026-12-06T07:00:00.000Z"})
    ev = dict(poller.poll_once())
    assert "alerts" not in ev and poller.state["kpis"]["unread_alerts"] == 1   # first fetch only seeds
    backend.alerts.append({"id": 2, "batch_id": 1, "type": "defect_rate", "message": "Batch 1 defect rate is 25.0%.", "defect_rate": 0.25, "is_read": 0, "created_at": "2026-12-06T08:30:00.000Z"})
    ev = dict(poller.poll_once())
    assert [a["id"] for a in ev["alerts"]] == [2] and poller.state["kpis"]["unread_alerts"] == 2
    assert poller.snapshot()["alerts"][0]["id"] == 2                           # newest first


def test_day_rollover_resets_counters(backend, settings):
    seed(backend, 10, 0)
    clock = {"now": NOW}
    client = FreshGuardClient(settings, transport=httpx.MockTransport(backend.handle))
    p = Poller(client, settings, EventBus(), alerts_every=0, now_fn=lambda: clock["now"])
    p.poll_once()
    assert p.state["kpis"]["total"] == 10
    clock["now"] = datetime(2026, 12, 7, 10, 0, tzinfo=timezone.utc)
    p.poll_once()
    assert p.state["kpis"]["total"] == 0 and p.state["kpis"]["defect_rate"] is None


def test_state_flags_small_samples(poller, backend):
    seed(backend, 3, 3)
    poller.poll_once()
    k = poller.state["kpis"]
    assert k["sample_ok"] is False and k["above_threshold"] is False and poller.state["by_product"][0]["low_sample"]


def test_event_bus_drops_oldest_for_slow_clients():
    bus = EventBus()
    q = bus.subscribe(maxsize=2)
    for i in range(4):
        bus.publish("x", i)
    assert [q.get_nowait()[1], q.get_nowait()[1]] == [2, 3]
    bus.unsubscribe(q)
    assert bus.subscribers == 0


def test_chunk_text_keeps_words_whole():
    parts = chunk_text("نسبة العيب النهاردة 12.31% من 333 فحص في الفترة", 14)
    assert "".join(parts) == "نسبة العيب النهاردة 12.31% من 333 فحص في الفترة" and all(len(p) < 30 for p in parts)


# ------------------------------------------------------------ live HTTP server
@contextmanager
def gateway(backend, settings, **kw):
    client = FreshGuardClient(settings, transport=httpx.MockTransport(backend.handle))
    a_settings = kw.pop("agent_settings", AgentSettings(llm_mode="mock"))
    if "agent" not in kw:   # pin the agent's clock too, otherwise "today" drifts away from the fixed test data
        kw["agent"] = FreshGuardAgent(ToolRegistry(client, settings, now_fn=lambda: NOW), MockLLM(), a_settings, now_fn=lambda: NOW)
    app = create_app(settings, client=client, agent_settings=a_settings, poll_interval=0.2, heartbeat_s=0.4, **kw)
    app.state.poller.now_fn = lambda: NOW
    server = uvicorn.Server(uvicorn.Config(app, host="127.0.0.1", port=0, log_level="warning"))
    t = threading.Thread(target=server.run, daemon=True)
    t.start()
    for _ in range(100):
        if server.started:
            break
        time.sleep(0.05)
    port = server.servers[0].sockets[0].getsockname()[1]
    try:
        yield f"http://127.0.0.1:{port}", app
    finally:
        server.should_exit = True
        t.join(5)


def sse_events(lines, until, timeout=6):
    """Yield (event, data) from an iterator of SSE lines until `until(event)` is true."""
    deadline, ev = time.time() + timeout, None
    for line in lines:
        if time.time() > deadline:
            pytest.fail("timed out waiting for SSE event")
        if line.startswith("event:"):
            ev = line[6:].strip()
        elif line.startswith("data:") and ev:
            yield ev, json.loads(line[5:])
            if until(ev):
                return


def test_dashboard_and_static_assets_are_served(backend, settings):
    with gateway(backend, settings) as (url, _):
        page = httpx.get(url + "/")
        assert page.status_code == 200 and "FreshGuard" in page.text and "/static/vendor/chart.umd.js" in page.text
        assert httpx.get(url + "/static/vendor/chart.umd.js").status_code == 200
        h = httpx.get(url + "/api/health").json()
        assert h["gateway"] == "ok" and h["llm"]["mode"] == "mock"


def test_sse_sends_snapshot_then_live_updates(backend, settings):
    seed(backend, 30, 5)
    with gateway(backend, settings) as (url, app):
        with httpx.stream("GET", url + "/api/stream", timeout=10) as r:
            assert r.headers["content-type"].startswith("text/event-stream")
            seen, lines = {}, r.iter_lines()
            gen = sse_events(lines, lambda e: e == "snapshot")
            ev, data = next(gen)
            seen[ev] = data
            assert ev == "snapshot" and data["state"]["kpis"]["total"] == 35 and len(data["feed"]) == 35
            backend.inspections.append(make_inspection(777, "apple", "defective", "mold", 2, "2026-12-06T09:30:00.000Z"))
            for ev, data in sse_events(lines, lambda e: e == "feed"):
                seen[ev] = data
            assert seen["feed"][0]["id"] == 777
        for _ in range(30):                                  # client left -> subscriber is cleaned up
            if app.state.bus.subscribers == 0:
                break
            time.sleep(0.1)
        assert app.state.bus.subscribers == 0


def test_chat_streams_route_tools_answer_and_done(backend, settings):
    seed(backend, 40, 20)
    with gateway(backend, settings) as (url, app):
        with httpx.stream("POST", url + "/api/chat", json={"message": "defect rate today?"}, timeout=15) as r:
            events = list(sse_events(r.iter_lines(), lambda e: e in ("done", "error")))
        kinds = [e for e, _ in events]
        assert kinds[0] == "start" and "route" in kinds and "tool" in kinds and "answer" in kinds and kinds[-1] == "done"
        answer = "".join(d["delta"] for e, d in events if e == "answer")
        done = events[-1][1]
        assert "33.33" in answer and done["verified"] and done["tools"][0]["name"] == "get_inspection_stats"
        assert app.state.meter.snapshot()["questions"] == 1
        sid = events[0][1]["session_id"]
        with httpx.stream("POST", url + "/api/chat", json={"message": "hello", "session_id": sid}, timeout=15) as r2:
            assert list(sse_events(r2.iter_lines(), lambda e: e == "done"))[0][1]["session_id"] == sid


@pytest.mark.parametrize("payload", [{"message": ""}, {"message": "x" * 2001}, {"message": "hi", "session_id": "bad id!"}, {}])
def test_chat_rejects_invalid_input(backend, settings, payload):
    with gateway(backend, settings) as (url, _):
        assert httpx.post(url + "/api/chat", json=payload).status_code == 422


def test_chat_is_rate_limited(backend, settings):
    with gateway(backend, settings, chat_rate_per_min=2) as (url, _):
        codes = []
        for _ in range(3):
            with httpx.stream("POST", url + "/api/chat", json={"message": "hello"}, timeout=10) as r:
                codes.append(r.status_code)
                list(r.iter_lines())
        assert codes == [200, 200, 429]


def test_chat_agent_crash_becomes_error_event(backend, settings):
    class Broken:
        llm = SimpleNamespace(name="stub")

        def run(self, *a, **k):
            raise RuntimeError("kaboom")
    with gateway(backend, settings, agent=Broken()) as (url, _):
        with httpx.stream("POST", url + "/api/chat", json={"message": "hi"}, timeout=10) as r:
            events = list(sse_events(r.iter_lines(), lambda e: e in ("done", "error")))
        assert events[-1][0] == "error" and "kaboom" in events[-1][1]["message"]
