"""Convert decision events into stable, deduplicable MQTT alert events."""
import json
import os
import sys
from datetime import datetime, timezone

INPUT_TOPIC = os.getenv("FRESHGUARD_DECISION_TOPIC", "freshguard/decision")
ALERT_TOPIC = os.getenv("FRESHGUARD_ALERT_TOPIC", "freshguard/alert")


def build_alert(decision):
    if not isinstance(decision, dict):
        raise ValueError("decision message must be a JSON object")
    code = decision.get("decision")
    if code == "ACCEPT_BIN":
        return None
    if code not in {"REJECT_BIN", "REVIEW_BIN"}:
        raise ValueError(f"unsupported decision: {code}")

    inspection_id = str(decision.get("inspection_id") or "").strip()
    if not inspection_id:
        raise ValueError("inspection_id is required for alerts")
    rejected = code == "REJECT_BIN"
    alert_type = "SPOILED_PRODUCT" if rejected else "QUALITY_WARNING"
    return {
        "alert_id": f"{inspection_id}:{alert_type}",
        "inspection_id": inspection_id,
        "alert_type": alert_type,
        "severity": "HIGH" if rejected else "MEDIUM",
        "product_id": decision.get("product_id"),
        "product_name": decision.get("product_name"),
        "message": "Spoiled product detected" if rejected else "Product requires manual inspection",
        "decision": code,
        "created_at": decision.get("captured_at") or datetime.now(timezone.utc).isoformat(),
    }


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code == 0:
        client.subscribe(INPUT_TOPIC, qos=1)
        print(f"[Alert Service] Connected; subscribed to {INPUT_TOPIC}")
    else:
        print(f"[Alert Service] MQTT connection failed: {reason_code}", file=sys.stderr)


def on_message(client, userdata, message):
    try:
        decision = json.loads(message.payload.decode("utf-8"))
        alert = build_alert(decision)
        if alert:
            info = client.publish(ALERT_TOPIC, json.dumps(alert), qos=1)
            if info.rc != 0:
                raise RuntimeError(f"MQTT publish failed: rc={info.rc}")
            print(f"[Alert Service] {alert['severity']} {alert['alert_type']} for {alert['inspection_id']}")
    except (UnicodeDecodeError, json.JSONDecodeError, TypeError, ValueError, RuntimeError) as exc:
        print(f"[Alert Service] Rejected decision message: {exc}", file=sys.stderr)


def main():
    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Missing dependency paho-mqtt. Install distributed-requirements.txt") from exc
    host = os.getenv("MQTT_HOST", "localhost")
    port = int(os.getenv("MQTT_PORT", "1883"))
    client = mqtt.Client(
        callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
        client_id=os.getenv("FRESHGUARD_ALERT_CLIENT_ID", "freshguard-alert-service"),
    )
    client.on_connect = on_connect
    client.on_message = on_message
    print(f"[Alert Service] Connecting to {host}:{port}")
    client.connect(host, port, 60)
    client.loop_forever()


if __name__ == "__main__":
    main()
