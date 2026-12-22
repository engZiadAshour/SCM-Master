# FreshGuard AI presentation outline

## Slide 1 — Project

FreshGuard AI: Smart Fruit & Vegetable Quality Monitoring System.

## Slide 2 — Problem and objective

- Manual quality checks can miss defects and create inconsistent records.
- The system classifies product images, records inspection decisions, and
  surfaces quality and waste indicators.

## Slide 3 — System architecture

Flutter app → Express API → Orange AI inference → MQTT decision flow → Backend
SQLite and local dashboard SQLite.

## Slide 4 — Inspection journey

Show image selection, AI result, inspection history, and in-app alerts.

## Slide 5 — AI model

- ResNet18 classifier with classes: fresh, green, cankered, rotten, and
  blackspotted.
- The deployed model currently supports oranges only.
- Low-confidence predictions are flagged for review.
- Insert verified evaluation metrics from `reports/final_test_evaluation` only
  after confirming the model evaluation is final.

## Slide 6 — Distributed services

- Mosquitto topics: `freshguard/ai/result` and `freshguard/decision`.
- The decision service, dashboard subscriber, and Backend bridge consume the
  same inspection ID for duplicate protection.
- The app uses REST for records and a WebSocket feed for live pending-review updates.

## Slide 7 — Backend, alerts, and analytics

- Express and SQLite store inspection and business records.
- Review and batch defect-rate alerts are available through the API.
- Manager reports use recorded production, waste, cost, and revenue data.

## Slide 8 — Data-grounded assistant

- Answers supported questions from inspection, production, waste, financial,
  and alert records.
- Shows source labels and declines unsupported questions.
- This is a deterministic query assistant, not an LLM.

## Slide 9 — Verification and live demo

- Backend suite: 164 passed, 0 failed, including upload orchestration,
  idempotent retries, HTTP/MQTT deduplication, and assistant grounding.
- Demonstrate one orange image through app, API, MQTT, dashboard, and alerts.
- Do not present the historical message-publishing throughput as end-to-end
  inspection latency.

## Slide 10 — Scope and next work

- Train and validate models for apple, tomato, and potato before enabling them.
- Run model tests and the Flutter app on a configured Python/Flutter machine.
- Add production and financial records for meaningful operational reports.
- Human review decisions now persist through the Backend API.
- Push notifications remain unavailable. WebSocket is connected to the Backend
  and protected with an expiring login token; most REST routes are not yet
  authenticated.
