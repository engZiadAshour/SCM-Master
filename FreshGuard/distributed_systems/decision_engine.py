"""FreshGuard MQTT decision engine.

Consumes AI predictions, validates the shared contract, and publishes:
- freshguard/decision: normalized business decision
- freshguard/sorting/command: logical destination command (software only)
"""
import json
import os
import sys
from datetime import datetime, timezone

INPUT_TOPIC = os.getenv("FRESHGUARD_AI_TOPIC", "freshguard/ai/result")
OUTPUT_TOPIC = os.getenv("FRESHGUARD_DECISION_TOPIC", "freshguard/decision")
SORTING_TOPIC = os.getenv("FRESHGUARD_SORTING_TOPIC", "freshguard/sorting/command")
VALID_DECISIONS = {"ACCEPT_BIN", "REVIEW_BIN", "REJECT_BIN"}


def parse_bool(value, default=False):
    if value is None:
        return default
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)) and value in (0, 1):
        return bool(value)
    if isinstance(value, str):
        normalized = value.strip().lower()
        if normalized in {"true", "1", "yes", "y"}:
            return True
        if normalized in {"false", "0", "no", "n", ""}:
            return False
    raise ValueError("needs_review must be a boolean")


def build_decision(data):
    """Pure transformation function, intentionally testable without MQTT."""
    if not isinstance(data, dict):
        raise ValueError("AI message must be a JSON object")

    inspection_id = str(data.get("inspection_id") or data.get("fruit_id") or "").strip()
    product_id = str(data.get("fruit_id") or data.get("product_id") or inspection_id).strip()
    product_name = str(data.get("fruit_type") or data.get("product_name") or "").strip()
    if not inspection_id:
        raise ValueError("inspection_id or fruit_id is required")
    if not product_id:
        raise ValueError("fruit_id or product_id is required")
    if not product_name:
        raise ValueError("fruit_type or product_name is required")

    condition = str(data.get("condition") or "").strip().lower()
    status = str(data.get("status") or "").strip().lower()
    if status not in {"good", "defective"}:
        status = "defective" if condition == "spoiled" else "good"

    confidence = float(data.get("confidence", 0))
    if not 0 <= confidence <= 1:
        raise ValueError("confidence must be between 0 and 1")

    needs_review = parse_bool(data.get("needs_review"), False)
    known_condition = condition in {"fresh", "spoiled"}
    contradictory = (status == "good" and condition == "spoiled") or (
        status == "defective" and condition == "fresh"
    )

    if needs_review or not known_condition or contradictory:
        decision = "REVIEW_BIN"
        needs_review = True
    elif status == "good":
        decision = "ACCEPT_BIN"
    else:
        decision = "REJECT_BIN"

    captured_at = data.get("captured_at") or datetime.now(timezone.utc).isoformat()
    result = {
        "inspection_id": inspection_id[:100],
        "product_id": product_id,
        "product_name": product_name[:100],
        "freshness_score": round(confidence * 100),
        "confidence": confidence,
        "decision": decision,
        "status": status,
        "defect_type": data.get("defect_type"),
        "needs_review": needs_review,
        "captured_at": captured_at,
        "model_version": data.get("model_version") or "unknown",
        "predicted_class": data.get("predicted_class"),
        "condition": condition or "uncertain",
        "source": "freshguard-ai",
    }
    if decision == "REJECT_BIN" and not result["defect_type"]:
        result["defect_type"] = "rotten"
    return result


def build_sorting_command(decision):
    if decision.get("decision") not in VALID_DECISIONS:
        raise ValueError("unsupported decision")
    return {
        "inspection_id": decision["inspection_id"],
        "fruit_id": decision["product_id"],
        "product_id": decision["product_id"],
        "product_name": decision["product_name"],
        "destination": decision["decision"],
        "decision": decision["decision"],
        "captured_at": decision["captured_at"],
    }


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code == 0:
        client.subscribe(INPUT_TOPIC, qos=1)
        print(f"[Decision Engine] Connected; subscribed to {INPUT_TOPIC}")
    else:
        print(f"[Decision Engine] MQTT connection failed: {reason_code}", file=sys.stderr)


def on_message(client, userdata, message):
    try:
        payload = json.loads(message.payload.decode("utf-8"))
        decision = build_decision(payload)
        sorting = build_sorting_command(decision)
        for topic, body in (
            (OUTPUT_TOPIC, decision),
            (SORTING_TOPIC, sorting),
        ):
            info = client.publish(topic, json.dumps(body), qos=1)
            if info.rc != 0:
                raise RuntimeError(f"MQTT publish failed for {topic}: rc={info.rc}")
        print(
            f"[Decision Engine] {decision['inspection_id']} -> "
            f"{decision['decision']} (decision + logical sorting command published)"
        )
    except (UnicodeDecodeError, json.JSONDecodeError, KeyError, TypeError, ValueError, RuntimeError) as exc:
        print(f"[Decision Engine] Rejected AI message: {exc}", file=sys.stderr)


def main():
    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Missing dependency paho-mqtt. Install distributed-requirements.txt") from exc

    host = os.getenv("MQTT_HOST", "localhost")
    port = int(os.getenv("MQTT_PORT", "1883"))
    client = mqtt.Client(
        callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
        client_id=os.getenv("FRESHGUARD_DECISION_CLIENT_ID", "freshguard-decision-engine"),
    )
    client.on_connect = on_connect
    client.on_message = on_message
    print(f"[Decision Engine] Connecting to {host}:{port}")
    client.connect(host, port, 60)
    client.loop_forever()


if __name__ == "__main__":
    main()
