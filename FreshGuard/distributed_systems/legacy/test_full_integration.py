import json
import time
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-full-integration-test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

message = {
    "inspection_id": "INT_TEST_001",
    "fruit_id": "FG_INT_001",
    "fruit_type": "Apple",
    "condition": "spoiled",
    "confidence": 0.97
}

info = client.publish(
    "freshguard/ai/result",
    json.dumps(message),
    qos=1
)

info.wait_for_publish()

print("Full Integration Test Message Sent!")
print("Inspection ID:", message["inspection_id"])

time.sleep(3)

client.loop_stop()
client.disconnect()

print("Integration Test Completed!")