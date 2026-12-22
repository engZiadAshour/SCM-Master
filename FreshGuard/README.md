# FreshGuard

FreshGuard is a software system for orange quality inspection. It combines a Flutter mobile app, Express/SQLite Backend, FastAPI computer-vision service, MQTT-based Distributed Systems services, and a Streamlit monitoring dashboard.

## Project folders

- `mobile/` — Flutter application
- `backend/` — Express API and Backend SQLite database
- `ai/` — orange image classifier and FastAPI service
- `distributed_systems/` — MQTT decision, alert, database and API bridge services, dashboard, and contract tests
- `infrastructure/` — Mosquitto configuration and Docker Compose
- `documentation/` — integration guide, API contract, runbook, reports and presentation
- `legacy/` — preserved historical scripts not required by the current software-only demo

## Current scope

- Current trained image classifier supports oranges only.
- Distributed decision, alert, local persistence, dashboard and Backend forwarding are implemented in the workspace.
- Sorting commands are logical software events; no physical sorter or motor is controlled.
- The AI Agent is not included yet; it will be integrated after its code is delivered.
- Backend REST routes are primarily intended for a trusted development network; review the Backend README and configure authentication/security before deployment.
- Backend and dashboard use separate SQLite databases.

## Quick setup

Follow `documentation/DEMO_RUNBOOK.md` for complete setup and terminal-by-terminal startup. Main prerequisites: Node.js 20+, Python 3.11, Flutter, and Docker Desktop or local Mosquitto.

## Distributed contract tests

From `distributed_systems/`:

```powershell
python -m unittest discover -s tests -v
```

These tests validate decision rules, alert generation, and the Backend payload mapping without requiring a live MQTT broker.

## Important verification boundary

Passing contract tests does not prove that the full system has run end-to-end. Before final submission, test a real image from a physical phone through Backend, the actual AI model, MQTT, decision processing, Backend storage, mobile history and dashboard.
