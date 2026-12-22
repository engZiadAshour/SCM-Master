"""Reliable MQTT decision-to-Backend bridge with manual acknowledgement."""
import json
import os
import queue
import sys
import threading
import time
from datetime import datetime, timezone
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

MQTT_TOPIC = os.getenv("FRESHGUARD_DECISION_TOPIC", "freshguard/decision")
ERROR_TOPIC = os.getenv("FRESHGUARD_BRIDGE_ERROR_TOPIC", "freshguard/errors/api_bridge")
API_URL = os.getenv("FRESHGUARD_API_URL", "http://localhost:3000/api/ingest/inspection")
LINE_ID = int(os.getenv("FRESHGUARD_LINE_ID", "1"))
API_TIMEOUT = float(os.getenv("FRESHGUARD_API_TIMEOUT", "8"))
MAX_RETRY_DELAY = int(os.getenv("FRESHGUARD_API_MAX_RETRY_DELAY", "30"))
pending = queue.Queue(maxsize=int(os.getenv("FRESHGUARD_BRIDGE_QUEUE_SIZE", "1000")))


def parse_bool(value, default=False):
    if value is None:
        return default
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)) and value in (0, 1):
        return bool(value)
    if isinstance(value, str):
        v = value.strip().lower()
        if v in {"true", "1", "yes"}:
            return True
        if v in {"false", "0", "no", ""}:
            return False
    raise ValueError("needs_review must be a boolean")


def to_api_inspection(decision):
    """Translate decision-engine events to the Backend inspection contract."""
    if not isinstance(decision, dict):
        raise ValueError("decision must be a JSON object")
    decision_code = decision.get("decision")
    if decision_code not in {"ACCEPT_BIN", "REVIEW_BIN", "REJECT_BIN"}:
        raise ValueError(f"unsupported decision: {decision_code}")

    inspection_id = str(decision.get("inspection_id") or "").strip()
    if not inspection_id or len(inspection_id) > 100:
        raise ValueError("inspection_id is required and must be <= 100 characters")

    confidence = float(decision.get("confidence", float(decision.get("freshness_score", 0)) / 100))
    if not 0 <= confidence <= 1:
        raise ValueError("confidence must be between 0 and 1")

    if decision_code == "REJECT_BIN":
        status = "defective"
    elif decision_code == "ACCEPT_BIN":
        status = "good"
    else:
        status = decision.get("status")
        if status not in {"good", "defective"}:
            status = "good"

    product_type = str(decision.get("product_name") or "").strip().lower()
    if not product_type:
        raise ValueError("product_name is required")
    captured_at = decision.get("captured_at") or datetime.now(timezone.utc).isoformat()
    needs_review = parse_bool(
        decision.get("needs_review"),
        default=(decision_code == "REVIEW_BIN"),
    )

    inspection = {
        "inspection_id": inspection_id,
        "product_type": product_type,
        "status": status,
        "confidence": confidence,
        "line_id": LINE_ID,
        "captured_at": captured_at,
        "needs_review": needs_review,
        "model_version": str(decision.get("model_version") or "freshguard-mqtt-bridge")[:50],
    }
    defect_type = decision.get("defect_type")
    if status == "defective":
        inspection["defect_type"] = str(defect_type or "rotten").strip().lower()
    return inspection


def post_inspection(inspection):
    request = Request(
        API_URL,
        data=json.dumps(inspection).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urlopen(request, timeout=API_TIMEOUT) as response:
        body = response.read().decode("utf-8", errors="replace")
        if response.status not in (200, 201):
            raise RuntimeError(f"API returned HTTP {response.status}: {body}")
        try:
            return json.loads(body) if body else {}
        except json.JSONDecodeError:
            return {}


def publish_error(client, reason, payload=None):
    event = {
        "service": "api_bridge",
        "reason": str(reason)[:1000],
        "payload": payload,
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    try:
        client.publish(ERROR_TOPIC, json.dumps(event), qos=1)
    except Exception:
        pass


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code != 0:
        print(f"[API Bridge] MQTT connection failed: {reason_code}", file=sys.stderr)
        return
    client.subscribe(MQTT_TOPIC, qos=1)
    print(f"[API Bridge] Connected; forwarding {MQTT_TOPIC} -> {API_URL}")


def on_message(client, userdata, message):
    try:
        decision = json.loads(message.payload.decode("utf-8"))
        inspection = to_api_inspection(decision)
    except (UnicodeDecodeError, json.JSONDecodeError, KeyError, TypeError, ValueError) as exc:
        print(f"[API Bridge] Invalid decision; sending to error topic: {exc}", file=sys.stderr)
        publish_error(client, exc, message.payload.decode("utf-8", errors="replace")[:2000])
        client.ack(message.mid, message.qos)
        return
    try:
        pending.put_nowait((message.mid, message.qos, decision, inspection))
    except queue.Full:
        # Do not acknowledge: broker can redeliver after the queue drains.
        print("[API Bridge] Pending queue full; leaving MQTT message unacknowledged", file=sys.stderr)


def forward_pending(client):
    while True:
        message_id, qos, decision, inspection = pending.get()
        delay = 1
        try:
            while True:
                try:
                    result = post_inspection(inspection)
                    print(
                        f"[API Bridge] Forwarded {inspection['inspection_id']} "
                        f"(Backend record {result.get('id', 'accepted')})"
                    )
                    client.ack(message_id, qos)
                    break
                except HTTPError as exc:
                    body = exc.read().decode("utf-8", errors="replace")
                    if 400 <= exc.code < 500:
                        # A permanent contract/auth error should not block the
                        # queue forever; preserve the rejected payload for diagnosis.
                        publish_error(client, f"Backend HTTP {exc.code}: {body}", inspection)
                        print(f"[API Bridge] Backend rejected event (HTTP {exc.code}); sent to error topic", file=sys.stderr)
                        client.ack(message_id, qos)
                        break
                    print(f"[API Bridge] Backend HTTP {exc.code}; retrying in {delay}s", file=sys.stderr)
                except (URLError, TimeoutError, RuntimeError, OSError) as exc:
                    print(f"[API Bridge] Backend unavailable; retrying in {delay}s: {exc}", file=sys.stderr)
                time.sleep(delay)
                delay = min(delay * 2, MAX_RETRY_DELAY)
        finally:
            pending.task_done()


def main():
    if LINE_ID < 1:
        raise ValueError("FRESHGUARD_LINE_ID must be a positive integer")
    if API_TIMEOUT <= 0:
        raise ValueError("FRESHGUARD_API_TIMEOUT must be positive")
    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Missing dependency paho-mqtt. Install distributed-requirements.txt") from exc

    host = os.getenv("MQTT_HOST", "localhost")
    port = int(os.getenv("MQTT_PORT", "1883"))
    client = mqtt.Client(
        callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
        client_id=os.getenv("FRESHGUARD_API_BRIDGE_CLIENT_ID", "freshguard-api-bridge"),
        clean_session=False,
    )
    client.manual_ack_set(True)
    client.on_connect = on_connect
    client.on_message = on_message
    threading.Thread(target=forward_pending, args=(client,), daemon=True).start()
    print(f"[API Bridge] Connecting to MQTT at {host}:{port}; API timeout={API_TIMEOUT}s")
    client.connect(host, port, 60)
    client.loop_forever()


if __name__ == "__main__":
    main()
