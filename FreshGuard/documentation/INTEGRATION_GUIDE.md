# FreshGuard Integration Guide

## Architecture

The current software integration is:

`Flutter Mobile -> Express Backend -> FastAPI Orange AI -> MQTT -> Decision Engine -> Decision / Sorting / Alert topics`

Two consumers persist/read the distributed output:
- Database Service stores MQTT decisions and alerts in the local database used by Streamlit.
- API Bridge forwards decisions to the Backend API, which is the source of records displayed by the Flutter app.

The Backend also stores the initial image-analysis result. The same `inspection_id` is reused in MQTT so the Backend unique source-ID index prevents a duplicate when API Bridge forwards the decision event.

## Current distributed services

| Service | Input | Output / responsibility |
|---|---|---|
| Decision Engine | `freshguard/ai/result` | Normalizes prediction and publishes decision + logical sorting command |
| Alert Service | `freshguard/decision` | Publishes high/medium quality alerts |
| Database Service | `freshguard/decision`, `freshguard/alert` | Idempotently stores local dashboard history |
| API Bridge | `freshguard/decision` | Retries temporary failures and forwards events to Backend |
| Streamlit Dashboard | Local `freshguard.db` | Displays inspections and alerts |

## Important integration contracts

- MQTT broker defaults to `localhost:1883`; override with `MQTT_HOST` and `MQTT_PORT`.
- AI publishes `inspection_id`, `fruit_id`, `fruit_type`, `condition`, `status`, `confidence`, `needs_review`, `captured_at`, and model metadata.
- Decision Engine routes uncertain, contradictory, or flagged results to `REVIEW_BIN`.
- API Bridge sends Backend-compatible `product_type`, `status`, `confidence`, `line_id`, `captured_at`, and review metadata.
- Backend's `inspection_id` uniqueness is the cross-path deduplication mechanism.
- Backend live review uses authenticated WebSocket `/live/inspections` on port 3000. The old port-8765 standalone WebSocket bridge is not required.

See `DISTRIBUTED_SYSTEMS_API.md` for the full message contract and `DEMO_RUNBOOK.md` for exact startup commands.
