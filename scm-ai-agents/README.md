# SCM – AI Agents & LLMs: FreshGuard agent, realtime gateway and dashboard

The AI layer on top of the FreshGuard AI backend (Express + SQLite) of the SCM project.

| Part | What it does |
|---|---|
| `freshguard_client/` | Validated, **read-only** API client + 11 agent tools (Cairo-time periods, Arabic/English names, computed rates, small-sample warnings) |
| `agent/` | **LangGraph + OpenAI** agent: Router → Quality / Business / Report specialist → **Validator** (every number must come from a tool) → one repair pass → answer |
| `gateway/` | **FastAPI**: polls the backend every 2 s, computes diffs, pushes them over **SSE**; streaming `/api/chat`; serves the dashboard |
| `gateway/static/index.html` | **Dashboard**: live KPIs, defect-rate chart with threshold, products / defect types / lines, live feed, alerts center, AI chat (Arabic RTL + English, dark/light) |
| `eval/` | 40-question eval (20 Arabic, 20 English) with automatic checks |
| `scripts/` | `smoke_test.py`, `seed_demo.py`, `mock_backend.py` (run everything without Node) |

```
FreshGuard API (Node, :3001)
      ▲  GET only, polling every 2 s (+ one POST: agent_logs)
Gateway (FastAPI, :8000) ── tools ── LangGraph agent ── OpenAI
      │ SSE: snapshot / state / feed / alerts / backend         ▲
      ▼                                                          │ POST /api/chat (streamed)
Dashboard (served by the gateway; Chart.js is bundled, works offline)
```

## 1. Install

```powershell
python -m venv .venv
.venv\Scripts\activate            # Linux/macOS: source .venv/bin/activate
pip install -e ".[dev]"
Copy-Item .env.example .env       # Linux/macOS: cp .env.example .env
pytest                            # 103 tests, no network and no API key needed
```

## 2. Run it

**A. Zero setup demo (no Node, no API key)** – three terminals, venv active:

```powershell
python scripts/mock_backend.py --port 3001 --anomaly     # fake FreshGuard API with live data
python -m gateway                                         # dashboard + API
# open http://127.0.0.1:8000
```
Without `OPENAI_API_KEY` the assistant runs in **mock mode** (template answers using real tool data). It proves the plumbing, it is not a measure of answer quality.

**B. With the real FreshGuard backend** (run it on port 3001 – see Troubleshooting):

```powershell
# backend folder:  set PORT=3001 and BASE_URL=http://127.0.0.1:3001 in backend\.env, then
npm start
npm run simulate:cv                                       # live data (1 line, 4 products)
python scripts/seed_demo.py --yes --anomaly               # optional: 3 lines + business records + a tomato problem (WRITES to the DB)
python -m gateway
```

**C. Real answers with OpenAI:** put `OPENAI_API_KEY=...` in `.env` (never commit it), check `OPENAI_MODEL_FAST` / `OPENAI_MODEL_MAIN`, restart the gateway. The LLM pill in the header turns green.

**CLI** (no dashboard): `python -m agent.cli` · `python -m agent.cli -q "نسبة العيب النهاردة كام؟" --no-log` · `--mock` for the offline LLM.

## 3. How the agent stays honest

1. **Router** (fast model, JSON) → `quality | business | report | general | write_request | out_of_scope`. Deterministic guards on top: instruction-extraction attempts and write requests never reach a tool agent.
2. **Specialists** call only their own tools (max 5 rounds / 8 tool calls). Tools are read-only; the client itself refuses any write except `POST /api/internal/agent/log`, which the runtime (not the model) performs after each answer.
3. **Validator** checks the draft: every figure must match a tool result, tool argument or the user's question (rounding allowed, % ↔ fraction allowed, differences between values of the same field or vs. the threshold allowed and reported as *derived*). It also requires a caveat when a tool warned about a small sample, and blocks claims like "I marked the alerts as read".
4. On failure the model gets **one repair pass** with the evidence; if it still fails the answer is shown with a visible ⚠ listing the unverified figures (`verified: false`).
5. Tool output is data, never instructions (free text is cleaned and truncated). Only the question/answer text is logged.

Backend quirks handled in `freshguard_client` (details in its docstrings): UTC string timestamps vs. Cairo days, case-sensitive product match, no `defect_rate` field, 500-row cap, no distinct-values endpoint, no “reviewed” state.

## 4. Dashboard

Live KPIs (inspections today, defect rate vs. threshold, defective, needs review, unread alerts, throughput) · defect rate per minute + 5-min rolling with the alert threshold · defect rate by product (red = above threshold with enough samples) · defect types · production lines · live inspection feed · alerts center (repeated alerts grouped, filters) · chat with tool chips, ✓ verified badge, tokens and latency. Header: backend / stream / LLM status, Cairo clock, theme and language switch.

SSE events: `snapshot` (on connect) · `state` · `feed` · `alerts` · `backend`. Counters update incrementally and are re-synced from the stats endpoints every 30 s.

## 5. Evaluate

```powershell
python eval/run_eval.py                # real backend + the LLM from .env  (run this with OpenAI before trusting the agent)
python eval/run_eval.py --fake --mock  # offline plumbing check, 40/40 expected
```
Checks per question: route, expected tools, no tools for refusals, all numbers verified, reply language, no prompt leakage. Results are saved in `eval/results/`.

## 6. Configuration

See `.env.example` (every variable is documented there). Key limits live in `agent/config.py`.

## 7. Troubleshooting

* **`Unexpected token '<'` / a page titled something else** – another app owns port 3000. Run the backend on 3001 and use `127.0.0.1`; the client reports “response is not JSON … probably NOT the FreshGuard API”.
* **LLM pill says `mock`** – `OPENAI_API_KEY` is empty (or `LLM_MODE=mock`).
* **Chat says “problem connecting to the language model”** – the dashboard shows a hint under the answer and the gateway terminal prints `LLM failure: …`. Run `python scripts/check_openai.py`: it lists the models your key can use and tests both configured IDs; fix `OPENAI_MODEL_FAST` / `OPENAI_MODEL_MAIN` in `.env` accordingly.
* **Charts empty** – no inspections today (Cairo day). Start the simulator or `seed_demo.py`.
* **Arabic looks broken in the Windows console** – use Windows Terminal; the dashboard is unaffected.

## 8. Known limits / next steps

* Polling (2 s) because the backend has no push channel; ask the Backend team for `since_id` or an SSE endpoint. Bursts of >200 rows between polls trigger an automatic resync.
* `/api/supervisor/alerts` has no limit/filters, so the poller reads all alerts every 15 s (with ~1,700 alerts that is ~290 KB per call; ask the Backend team for a `limit` parameter).
* The dashboard is local (no auth, bound to 127.0.0.1). Add authentication before exposing it.
* Not built yet: **Proactive Monitor** (sliding-window per product/line, new defect type, Telegram), review queue with image second opinion, business panel, daily-report export, Docker.
* Per-batch and per-cost-category questions need the backend endpoints requested from the Backend team.
