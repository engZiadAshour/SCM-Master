import paho.mqtt.client as mqtt
import json

BROKER = "localhost"
PORT = 1883
TOPIC = "freshguard/ai/result"


def on_connect(client, userdata, flags, reason_code, properties):
    print("Connected to FreshGuard MQTT Broker!")
    client.subscribe(TOPIC)
    print(f"Subscribed to: {TOPIC}")


def on_message(client, userdata, msg):
    print("\nNew message received!")

    data = json.loads(msg.payload.decode())

    print("Event ID:", data["event_id"])
    print("Fruit ID:", data["fruit_id"])
    print("Fruit Type:", data["fruit_type"])
    print("Condition:", data["condition"])
    print("Confidence:", data["confidence"])


client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-subscriber"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect(BROKER, PORT, 60)

print("Waiting for messages...")
client.loop_forever()