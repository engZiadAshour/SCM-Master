# SCM – Supply Chain Management System

## Project Overview
SCM is a collaborative Supply Chain Management project developed by multiple specialized teams.

The project integrates software engineering, artificial intelligence, data analysis, and distributed systems to build a comprehensive solution.

## Project Teams & Repositories

| Team | Repository |
|---|---|
| Backend & Database | SCM-Backend-Database |
| Data Analysis | SCM-Data-Analysis |
| Distributed Systems | SCM-Distributed-System |
| AI & Computer Vision | SCM-AI-Computer-Vision |
| Mobile Application | SCM-Mobile-App |
| AI Agents & LLMs | SCM-AI-Agents-LLMs |

## Project Structure
Each team maintains its own independent repository, while this repository serves as the central hub for all SCM subprojects.

## Run the image AI service

Use Python 3.11 in a virtual environment. Install the dependencies from this
directory, then start the API:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
$env:FRESHGUARD_MQTT_ENABLED = "true"
$env:MQTT_HOST = "localhost"
python -m uvicorn backend.app:app --host 0.0.0.0 --port 8000
```

The Orange AI v2 classifier supports five classes: `fresh`, `green`, `cankered`,
`rotten`, and `blackspotted`. `POST /predict/image` accepts multipart field
`file` or `image` and returns the FreshGuard status, defect type, confidence,
 review flag, and `final_classification`. It also applies green-peel calibration
 for unripe oranges captured on glossy conveyor belts.

`POST /process_video` accepts `video` or `file` and returns a job ID. Poll
`GET /status/{job_id}` until `stage` is `completed`; results are available from
`GET /output/{job_id}/results.json`, `results.csv`, and `annotated.mp4`.
The status response includes aggregate good/bad totals, class breakdown, and
classified fruit records.

With MQTT enabled, image predictions publish to `freshguard/ai/result`. Start
Mosquitto before enabling that setting. Install a platform-appropriate PyTorch
build if the default `pip` resolver does not match the computer's CPU/GPU setup.

Install Mosquitto and start the FreshGuard backend separately as described in
the workspace `INTEGRATION_GUIDE.md`.

## Collaboration
Each team is responsible for developing, maintaining, and documenting its assigned module.

## Technologies
To be updated by the respective teams.

---
**SCM Project – Main Repository**
