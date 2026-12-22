import json
import time
import paho.mqtt.client as mqtt

TOTAL_MESSAGES = 100

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-throughput-test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

start = time.perf_counter()

for i in range(TOTAL_MESSAGES):
    message = {
        "inspection_id": f"THROUGHPUT_{i:03}",
        "fruit_id": f"FG_THR_{i:03}",
        "fruit_type": "Apple",
        "condition": "fresh",
        "confidence": 0.98
    }

    client.publish(
        "freshguard/ai/result",
        json.dumps(message),
        qos=1
    )

client.disconnect()

elapsed = time.perf_counter() - start

print("Total Messages:", TOTAL_MESSAGES)
print("Total Time:", round(elapsed, 3), "seconds")
print("Throughput:", round(TOTAL_MESSAGES / elapsed, 2), "messages/second")