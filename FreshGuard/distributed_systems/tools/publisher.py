import paho.mqtt.client as mqtt
import json
import time

BROKER = "localhost"
PORT = 1883
TOPIC = "freshguard/ai/result"

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-publisher"
)

client.connect(BROKER, PORT, 60)

message = {
    "event_id": "EVT003",
    "fruit_id": "ORANGE003",
    "fruit_type": "orange",
    "condition": "uncertain",
    "confidence": 0.96
}

client.loop_start()

time.sleep(1)

result = client.publish(TOPIC, json.dumps(message), qos=1)

result.wait_for_publish()

print("Message sent successfully!")
print(json.dumps(message, indent=4))

client.loop_stop()
client.disconnect()