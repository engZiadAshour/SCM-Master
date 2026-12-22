import asyncio
import json
import logging
import os
from datetime import datetime, timezone

import paho.mqtt.client as mqtt
import websockets

# MQTT Configuration
MQTT_BROKER = os.getenv("MQTT_HOST", "localhost")
MQTT_PORT = int(os.getenv("MQTT_PORT", "1883"))

# WebSocket Configuration
WEBSOCKET_HOST = os.getenv("FRESHGUARD_WS_HOST", "0.0.0.0")
WEBSOCKET_PORT = int(os.getenv("FRESHGUARD_WS_PORT", "8765"))

# Topics monitored by FreshGuard
MQTT_TOPICS = [
    "freshguard/ai/result",
    "freshguard/decision",
    "freshguard/alert"
]

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)

connected_clients = set()
event_loop = None


async def broadcast_event(message):
    if not connected_clients:
        logging.info("No WebSocket clients connected")
        return

    data = json.dumps(message)

    clients = list(connected_clients)

    results = await asyncio.gather(
        *(client.send(data) for client in clients),
        return_exceptions=True
    )

    for client, result in zip(clients, results):
        if isinstance(result, Exception):
            logging.warning("Removing disconnected client")
            connected_clients.discard(client)


def on_message(client, userdata, msg):
    try:
        raw_data = msg.payload.decode("utf-8")

        try:
            payload = json.loads(raw_data)
        except json.JSONDecodeError:
            payload = {"raw": raw_data}

        event = {
            "event": msg.topic.split("/")[-1],
            "topic": msg.topic,
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "data": payload
        }

        logging.info("MQTT message received: %s", msg.topic)

        event_loop.call_soon_threadsafe(
            lambda: asyncio.create_task(
                broadcast_event(event)
            )
        )

    except Exception:
        logging.exception("Error processing MQTT message")


def on_connect(client, userdata, flags, reason_code, *extra):
    if reason_code == 0:
        logging.info("Connected to MQTT Broker")

        for topic in MQTT_TOPICS:
            client.subscribe(topic)
            logging.info("Subscribed to: %s", topic)

    else:
        logging.error("MQTT connection failed: %s", reason_code)


async def websocket_handler(websocket, path=None):
    connected_clients.add(websocket)

    logging.info(
        "New WebSocket client connected. Total clients: %s",
        len(connected_clients)
    )

    try:
        await websocket.wait_closed()

    finally:
        connected_clients.discard(websocket)
        logging.info("WebSocket client disconnected")


async def main():
    global event_loop

    event_loop = asyncio.get_running_loop()

    mqtt_client = mqtt.Client(
        client_id="freshguard_websocket_bridge"
    )

    mqtt_client.on_connect = on_connect
    mqtt_client.on_message = on_message

    mqtt_client.connect(
        MQTT_BROKER,
        MQTT_PORT,
        keepalive=60
    )

    mqtt_client.loop_start()

    logging.info("Starting WebSocket Server...")

    try:
        async with websockets.serve(
            websocket_handler,
            WEBSOCKET_HOST,
            WEBSOCKET_PORT
        ):
            logging.info(
                "WebSocket Server running on port %s",
                WEBSOCKET_PORT
            )

            await asyncio.Future()

    finally:
        mqtt_client.loop_stop()
        mqtt_client.disconnect()


if __name__ == "__main__":
    try:
        asyncio.run(main())

    except KeyboardInterrupt:
        logging.info("Bridge stopped")
