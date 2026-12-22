import json
import time
import uuid
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard_websocket_test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

inspection_id = "WS_TEST_" + str(uuid.uuid4())[:8]

message = {
    "inspection_id": inspection_id,
    "fruit_id": "FG_WS_TEST",
    "fruit_type": "Apple",
    "condition": "spoiled",
    "confidence": 0.98
}

print("Sending test message...")
print(json.dumps(message, indent=4))

info = client.publish(
    "freshguard/ai/result",
    json.dumps(message),
    qos=1
)

info.wait_for_publish()

print("\nMessage published:", info.is_published())
print("Inspection ID:", inspection_id)
print("\nCheck WebSocket Client 1 and Client 2 terminals.")

time.sleep(3)
client.loop_stop()
client.disconnect()