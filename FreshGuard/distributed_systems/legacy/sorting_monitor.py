import paho.mqtt.client as mqtt
import json

BROKER = "localhost"
PORT = 1883
TOPIC = "freshguard/sorting/command"


def on_connect(client, userdata, flags, reason_code, properties):
    print("Sorting Monitor Connected!")
    client.subscribe(TOPIC)
    print(f"Listening to: {TOPIC}")


def on_message(client, userdata, msg):
    data = json.loads(msg.payload.decode())

    print("\nNew Sorting Command Received!")
    print("Fruit ID:", data["fruit_id"])
    print("Condition:", data["condition"])
    print("Destination:", data["destination"])


client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-sorting-monitor"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect(BROKER, PORT, 60)

print("Sorting Monitor is running...")
client.loop_forever()