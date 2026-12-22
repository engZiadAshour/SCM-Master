# FreshGuard Distributed Systems — MQTT Contract

## Scope

This contract connects the orange AI service, distributed decision/alert services, the Backend API, and the local Streamlit dashboard. The sorting command is a **logical software event only**; no physical conveyor or motor is controlled by this project version.

## Broker

- Broker: Eclipse Mosquitto
- Host: `MQTT_HOST` (default `localhost`)
- Port: `MQTT_PORT` (default `1883`)
- QoS: 1 for inspection and alert events
- Local development broker currently allows anonymous connections. Do not expose it to an untrusted network.

## Topics

| Topic | Publisher | Subscribers | Purpose |
|---|---|---|---|
| `freshguard/ai/result` | FastAPI AI service | Decision Engine | Model prediction |
| `freshguard/decision` | Decision Engine | Database Service, Alert Service, API Bridge | Normalized business decision |
| `freshguard/sorting/command` | Decision Engine | Optional logical consumer | Accepted/review/rejected destination |
| `freshguard/alert` | Alert Service | Database Service / monitoring | Quality alert |
| `freshguard/errors/api_bridge` | API Bridge | Optional monitoring | Invalid or permanently rejected API events |

## AI result payload

```json
{
  "inspection_id": "FG-UUID",
  "fruit_id": "FG-UUID",
  "fruit_type": "orange",
  "condition": "fresh",
  "status": "good",
  "confidence": 0.98,
  "needs_review": false,
  "defect_type": null,
  "captured_at": "2026-12-01T10:00:00Z",
  "model_version": "orange-resnet18-v1",
  "predicted_class": "fresh"
}
```

`inspection_id` is the cross-service idempotency key. The AI service generates it if the caller does not supply one. `confidence` must be between 0 and 1. The current trained image classifier supports oranges only.

## Decision rules

- `status=good` and `condition=fresh` with no review flag → `ACCEPT_BIN`.
- `status=defective` and `condition=spoiled` with no review flag → `REJECT_BIN`.
- `needs_review=true`, unknown condition, or contradictory status/condition → `REVIEW_BIN`.

The Decision Engine publishes a normalized event to `freshguard/decision` and a logical destination event to `freshguard/sorting/command`. Contradictory model fields are routed to review rather than silently accepted or rejected.

## Decision payload

The decision includes `inspection_id`, `product_id`, `product_name`, `decision`, `confidence`, `freshness_score` (legacy confidence percentage for dashboard compatibility), `status`, `defect_type`, `needs_review`, `captured_at`, and model metadata.

## Alert payload

Only rejected and review decisions generate alerts. `alert_id` is deterministic (`inspection_id:alert_type`) so the local database can ignore QoS redelivery duplicates.

## Backend bridge contract

The API Bridge converts `freshguard/decision` to:

`POST /api/ingest/inspection`

Fields: `inspection_id`, `product_type`, `status`, `confidence`, `line_id`, `captured_at`, `needs_review`, `model_version`, and `defect_type` when status is defective.

The Backend's unique `inspection_id` index makes the HTTP image-upload result and the MQTT copy idempotent. The bridge manually acknowledges a QoS 1 message only after Backend acceptance or after recording a permanent 4xx failure on `freshguard/errors/api_bridge`. Temporary Backend/network failures are retried with exponential backoff.

## Database behavior

The local `freshguard.db` stores decisions and alerts for Streamlit. It is separate from the Backend SQLite database used by Flutter. Duplicate inspection IDs and alert IDs are ignored. Existing inspection rows are retained during schema migration.

## WebSocket

The current Flutter live-review feed uses the authenticated Backend WebSocket:

`ws://<server>:3000/live/inspections`

The older standalone WebSocket bridge on port 8765 is historical and is not required for the current integrated demo.

## Reliability notes

- MQTT QoS 1 is at-least-once delivery, not exactly-once delivery; consumers therefore use stable IDs and unique database indexes.
- The local broker configuration is for trusted local development only.
- The sorting topic is a logical integration output. A physical sorter is out of scope.
