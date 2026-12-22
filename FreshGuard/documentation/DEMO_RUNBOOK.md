# FreshGuard — End-to-End Demo Runbook

This runbook starts the current software-only system. The AI Agent is not included yet and will be integrated when its source is delivered.

## 1. Prerequisites

- Node.js 20+
- Python 3.11 (recommended by the AI project)
- Flutter SDK and Android Studio for the mobile app
- Docker Desktop (or a local Mosquitto broker)
- A physical Android phone on the same Wi-Fi as the PC, or Android emulator

## 2. One-time setup

From the `FreshGuard` workspace root:

### Backend

```powershell
cd backend
npm ci
Copy-Item .env.example .env
npm run init-db
```

Configure `backend/.env` as documented in `backend/README.md`. Set the AI URL to `http://localhost:8000/predict/image`. Configure the login credentials and JWT secret if testing the authenticated live WebSocket feed. Return to the workspace root after setup.

### AI

```powershell
cd ai
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

Install a platform-compatible PyTorch build if the default resolver does not match the computer. The committed model weights must be present. The image model supports oranges only.

### Distributed Systems

From the workspace root:

```powershell
python -m venv .ds-venv
.\.ds-venv\Scripts\Activate.ps1
python -m pip install -r distributed-requirements.txt
```

### Mobile

```powershell
cd mobile
flutter pub get
```

## 3. Start services

Run each long-lived service in a separate VS Code terminal. Use the workspace root as the starting directory unless a different directory is shown.

### Terminal 1 — Mosquitto

```powershell
docker compose -f infrastructure/docker-compose.yml up -d mosquitto
```

### Terminal 2 — Backend

```powershell
cd backend
npm start
```

Health check: `http://localhost:3000/health`

### Terminal 3 — AI service

```powershell
cd ai
.\.venv\Scripts\Activate.ps1
$env:FRESHGUARD_MQTT_ENABLED = "true"
$env:MQTT_HOST = "localhost"
$env:MQTT_PORT = "1883"
python -m uvicorn backend.app:app --host 0.0.0.0 --port 8000
```

Health check: `http://localhost:8000/health`

### Terminal 4 — Decision Engine

```powershell
cd distributed_systems
python decision_engine.py
```

### Terminal 5 — Alert Service

```powershell
cd distributed_systems
python alert_service.py
```

### Terminal 6 — Database Service

```powershell
cd distributed_systems
python database_service.py
```

### Terminal 7 — MQTT-to-Backend API Bridge

```powershell
cd distributed_systems
$env:FRESHGUARD_API_URL = "http://localhost:3000/api/ingest/inspection"
$env:FRESHGUARD_LINE_ID = "1"
$env:MQTT_HOST = "localhost"
python api_bridge.py
```

### Terminal 8 — Mobile app

For Android emulator:

```powershell
cd mobile
flutter run --dart-define=USE_MOCK_DATA=false --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

For a physical phone, replace `10.0.2.2` with the PC's LAN IPv4 address. Keep both devices on the same Wi-Fi and allow inbound TCP port 3000 in Windows Firewall. If using the authenticated live-review feed, configure the login account and use the matching server address for the WebSocket.

### Optional Terminal 9 — Streamlit dashboard

```powershell
cd distributed_systems
streamlit run dashboard.py
```

## 4. Expected image flow

1. In the app, choose New Inspection, select Orange, and submit a JPG/PNG.
2. The app sends the image to Backend `POST /api/ingest/analyze`.
3. Backend calls AI `POST /predict/image` and passes a stable `inspection_id`.
4. AI returns its prediction and publishes the same ID to `freshguard/ai/result`.
5. Decision Engine publishes `freshguard/decision` and `freshguard/sorting/command`.
6. Alert Service publishes `freshguard/alert` for rejected/review items.
7. Database Service stores decisions and alerts in local `distributed_systems/freshguard.db`.
8. API Bridge forwards the decision to Backend `POST /api/ingest/inspection`. The Backend's unique inspection ID prevents the MQTT copy from creating a duplicate record after the initial image-analysis request.
9. Flutter reads Backend data; Streamlit reads the local MQTT database.

The Backend database and local dashboard database are separate stores by design.

## 5. Verify the system

- Backend: `http://localhost:3000/health`
- AI: `http://localhost:8000/health`
- Backend API docs: `http://localhost:3000/docs`
- AI docs: `http://localhost:8000/docs`
- Dashboard: Streamlit prints its local URL, usually `http://localhost:8501`
- Distributed contract tests:

```powershell
cd distributed_systems
python -m unittest discover -s tests -v
```

## 6. Shutdown

Stop each terminal with `Ctrl+C`. Stop Mosquitto from the workspace root:

```powershell
docker compose -f infrastructure/docker-compose.yml down
```

## 7. Known boundaries

- The image classifier currently supports oranges only.
- The sorting command is a logical software event; no motor or physical conveyor is controlled.
- The local dashboard database is not the same file as the Backend database.
- Push notifications are not configured; the app uses REST and the authenticated Backend WebSocket feed.
- AI Agent code is not included in this release.
- A real phone-to-server end-to-end run and real model inference must be verified on the target PC before claiming final acceptance.
