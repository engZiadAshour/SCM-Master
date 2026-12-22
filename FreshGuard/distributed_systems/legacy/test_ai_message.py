import json
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-ai-test"
)

client.connect("localhost", 1883, 60)

message = {
    "fruit_id": "FG010",
    "fruit_type": "Apple",
    "condition": "fresh",
    "confidence": 0.99
}

client.publish(
    "freshguard/ai/result",
    json.dumps(message),
    qos=1
)

print("AI Test Message Sent Successfully!")

client.disconnect()