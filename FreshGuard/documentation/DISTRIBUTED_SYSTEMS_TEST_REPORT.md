# FreshGuard Distributed Systems — Test Report

## Scope of this report

This report distinguishes offline contract tests from tests that require the full running system. The AI Agent is not included in the current scope.

## Automated tests run for the updated distributed contracts

Command:

```powershell
python -m unittest discover -s tests -v
```

Result in the build environment:

- **11 passed**
- **0 failed**
- Coverage: decision mapping, review routing, contradictory model fields, boolean parsing, confidence validation, sorting-command generation, alert generation, and Backend API payload mapping.

Python syntax compilation also completed for the updated Distributed Systems modules.

## What these tests do not prove

The contract tests do not connect to a live Mosquitto broker, call the real Backend, load the trained PyTorch model, launch Streamlit, or run Flutter on a device. They do not replace a full end-to-end acceptance test.

## Required target-machine verification

1. Start Mosquitto and verify port 1883 is reachable.
2. Start Backend and confirm `/health`.
3. Start AI service and confirm `/health` and `/predict/image`.
4. Start Decision Engine, Alert Service, Database Service and API Bridge.
5. Upload an actual orange image from Flutter.
6. Confirm the same `inspection_id` is visible in Backend and local dashboard storage without duplicate rows.
7. Confirm accepted/review/rejected decision and alert behavior.
8. Confirm the Flutter history and review screen refresh as expected.
9. Run Backend `npm run test:all`, Flutter `flutter analyze` and `flutter test`, and the AI team's model tests after the latest changes.

## Historical performance figures

Earlier reports recorded a 100-message publishing throughput measurement. That measures the publisher operation, not full end-to-end processing latency, and should not be presented as the complete system's throughput.

## Conclusion

The updated distributed message contracts pass their offline unit tests. Live broker, real model, Backend, Flutter and full phone-to-dashboard integration still require execution on the target development machine.
