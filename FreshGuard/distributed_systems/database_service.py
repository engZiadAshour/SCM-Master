"""Persist MQTT decisions and alerts for the local Streamlit dashboard."""
import json
import os
import sqlite3
import sys
import threading
from pathlib import Path
from datetime import datetime, timezone

BASE_DIR = Path(__file__).resolve().parent
DB_PATH = Path(os.getenv("FRESHGUARD_DS_DB_PATH", str(BASE_DIR / "freshguard.db"))).expanduser()
DECISION_TOPIC = os.getenv("FRESHGUARD_DECISION_TOPIC", "freshguard/decision")
ALERT_TOPIC = os.getenv("FRESHGUARD_ALERT_TOPIC", "freshguard/alert")

connection = sqlite3.connect(DB_PATH, timeout=15, check_same_thread=False)
connection.row_factory = sqlite3.Row
db_lock = threading.Lock()


def ensure_column(table, column, declaration):
    existing = {row["name"] for row in connection.execute(f"PRAGMA table_info({table})")}
    if column not in existing:
        connection.execute(f"ALTER TABLE {table} ADD COLUMN {column} {declaration}")


def initialize_database():
    with db_lock:
        connection.execute("""
            CREATE TABLE IF NOT EXISTS inspections (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                product_id TEXT,
                product_name TEXT,
                freshness_score INTEGER,
                decision TEXT,
                timestamp TEXT
            )
        """)
        migrations = {
            "inspection_id": "TEXT",
            "confidence": "REAL",
            "status": "TEXT",
            "defect_type": "TEXT",
            "needs_review": "INTEGER NOT NULL DEFAULT 0",
            "model_version": "TEXT",
            "predicted_class": "TEXT",
            "condition": "TEXT",
            "source": "TEXT",
        }
        for column, declaration in migrations.items():
            ensure_column("inspections", column, declaration)

        # Preserve historical rows but clear duplicate source IDs before adding
        # the unique index. New messages are then idempotent by inspection_id.
        connection.execute("""
            UPDATE inspections
            SET inspection_id = NULL
            WHERE inspection_id IS NOT NULL
              AND rowid NOT IN (
                SELECT MIN(rowid) FROM inspections
                WHERE inspection_id IS NOT NULL GROUP BY inspection_id
              )
        """)
        connection.execute("""
            CREATE UNIQUE INDEX IF NOT EXISTS idx_ds_inspection_source
            ON inspections(inspection_id) WHERE inspection_id IS NOT NULL
        """)
        connection.execute("""
            CREATE TABLE IF NOT EXISTS alerts (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                alert_id TEXT NOT NULL UNIQUE,
                inspection_id TEXT,
                alert_type TEXT NOT NULL,
                severity TEXT NOT NULL,
                product_id TEXT,
                product_name TEXT,
                message TEXT,
                decision TEXT,
                created_at TEXT NOT NULL
            )
        """)
        connection.commit()


def save_decision(data):
    required = ("inspection_id", "product_id", "product_name", "decision")
    missing = [key for key in required if data.get(key) in (None, "")]
    if missing:
        raise ValueError(f"missing decision fields: {', '.join(missing)}")
    if data["decision"] not in {"ACCEPT_BIN", "REVIEW_BIN", "REJECT_BIN"}:
        raise ValueError("invalid decision code")
    with db_lock:
        cursor = connection.execute("""
            INSERT OR IGNORE INTO inspections
                (inspection_id, product_id, product_name, freshness_score,
                 decision, timestamp, confidence, status, defect_type,
                 needs_review, model_version, predicted_class, condition, source)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (
            str(data["inspection_id"]),
            str(data["product_id"]),
            str(data["product_name"]),
            int(data.get("freshness_score", 0)),
            data["decision"],
            data.get("captured_at") or data.get("timestamp") or datetime.now(timezone.utc).isoformat(),
            data.get("confidence"),
            data.get("status"),
            data.get("defect_type"),
            1 if data.get("needs_review") else 0,
            data.get("model_version"),
            data.get("predicted_class"),
            data.get("condition"),
            data.get("source"),
        ))
        connection.commit()
        return cursor.rowcount == 1


def save_alert(data):
    required = ("alert_id", "alert_type", "severity", "created_at")
    missing = [key for key in required if data.get(key) in (None, "")]
    if missing:
        raise ValueError(f"missing alert fields: {', '.join(missing)}")
    with db_lock:
        cursor = connection.execute("""
            INSERT OR IGNORE INTO alerts
                (alert_id, inspection_id, alert_type, severity, product_id,
                 product_name, message, decision, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (
            str(data["alert_id"]), data.get("inspection_id"), data["alert_type"],
            data["severity"], data.get("product_id"), data.get("product_name"),
            data.get("message"), data.get("decision"), data["created_at"],
        ))
        connection.commit()
        return cursor.rowcount == 1


def on_connect(client, userdata, flags, reason_code, properties):
    if reason_code == 0:
        client.subscribe([(DECISION_TOPIC, 1), (ALERT_TOPIC, 1)])
        print(f"[Database Service] Connected; listening to {DECISION_TOPIC} and {ALERT_TOPIC}")
    else:
        print(f"[Database Service] MQTT connection failed: {reason_code}", file=sys.stderr)


def on_message(client, userdata, message):
    try:
        data = json.loads(message.payload.decode("utf-8"))
        if message.topic == DECISION_TOPIC:
            inserted = save_decision(data)
            label = "Saved inspection" if inserted else "Duplicate inspection ignored"
            print(f"[Database Service] {label}: {data.get('inspection_id')}")
        elif message.topic == ALERT_TOPIC:
            inserted = save_alert(data)
            label = "Saved alert" if inserted else "Duplicate alert ignored"
            print(f"[Database Service] {label}: {data.get('alert_id')}")
    except (UnicodeDecodeError, json.JSONDecodeError, TypeError, ValueError, sqlite3.Error) as exc:
        print(f"[Database Service] Message rejected: {exc}", file=sys.stderr)


def main():
    initialize_database()
    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Missing dependency paho-mqtt. Install distributed-requirements.txt") from exc
    host = os.getenv("MQTT_HOST", "localhost")
    port = int(os.getenv("MQTT_PORT", "1883"))
    client = mqtt.Client(
        callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
        client_id=os.getenv("FRESHGUARD_DB_CLIENT_ID", "freshguard-database-service"),
    )
    client.on_connect = on_connect
    client.on_message = on_message
    print(f"[Database Service] Database: {DB_PATH}")
    print(f"[Database Service] Connecting to MQTT at {host}:{port}")
    try:
        client.connect(host, port, 60)
        client.loop_forever()
    finally:
        with db_lock:
            connection.close()


if __name__ == "__main__":
    main()
