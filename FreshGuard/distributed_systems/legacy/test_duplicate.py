import json
import time
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-duplicate-test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

message = {
    "inspection_id": "TEST_DUPLICATE_001",
    "fruit_id": "FG_DUP_001",
    "fruit_type": "Apple",
    "condition": "spoiled",
    "confidence": 0.97
}

for i in range(2):
    client.publish(
        "freshguard/ai/result",
        json.dumps(message),
        qos=1
    )
    print(f"Message {i + 1} sent")
    time.sleep(1)

time.sleep(3)

client.loop_stop()
client.disconnect()

print("Duplicate test completed!")