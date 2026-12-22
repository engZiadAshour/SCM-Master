import json
import time
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-load-test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

for i in range(1, 21):
    message = {
        "inspection_id": f"LOAD_TEST_{i:03}",
        "fruit_id": f"FG_LOAD_{i:03}",
        "fruit_type": "Apple" if i % 2 == 0 else "Orange",
        "condition": (
            "fresh" if i % 3 == 0
            else "spoiled" if i % 3 == 1
            else "unknown"
        ),
        "confidence": 0.95
    }

    info = client.publish(
        "freshguard/ai/result",
        json.dumps(message),
        qos=1
    )

    info.wait_for_publish()
    print(f"Message {i}/20 sent")

client.loop_stop()
client.disconnect()

print("\nLoad Test Completed!")
print("Total messages sent: 20")