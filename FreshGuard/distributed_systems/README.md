# Distributed Systems Services

## Current services

- `decision_engine.py`: validates AI events and publishes normalized decisions plus logical sorting commands.
- `alert_service.py`: publishes deduplicable quality alerts for rejected/review items.
- `database_service.py`: stores decisions and alerts in local SQLite.
- `api_bridge.py`: forwards decisions to Backend with QoS 1 manual acknowledgements and retry.
- `dashboard.py`: Streamlit dashboard for local inspections and alerts.
- `tests/`: offline contract tests.
- `tools/publisher.py`: sample MQTT message publisher.
- `legacy/`: retained historical scripts not required by the current integrated run.

## Install

From workspace root:

```powershell
python -m venv .ds-venv
.\.ds-venv\Scripts\Activate.ps1
python -m pip install -r distributed-requirements.txt
```

## Run

Run each command in its own terminal from the workspace root:

```powershell
cd distributed_systems
python decision_engine.py
```

```powershell
cd distributed_systems
python alert_service.py
```

```powershell
cd distributed_systems
python database_service.py
```

```powershell
cd distributed_systems
$env:FRESHGUARD_API_URL = "http://localhost:3000/api/ingest/inspection"
$env:FRESHGUARD_LINE_ID = "1"
python api_bridge.py
```

Optional dashboard:

```powershell
cd distributed_systems
streamlit run dashboard.py
```

## Tests

```powershell
cd distributed_systems
python -m unittest discover -s tests -v
```

The tests do not require a live broker. The full integration still requires Mosquitto, Backend, AI, and a device/emulator.
