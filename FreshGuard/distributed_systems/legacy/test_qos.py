import json
import time
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-qos-test"
)

client.connect("localhost", 1883, 60)
client.loop_start()

message = {
    "inspection_id": "QOS_TEST_002",
    "fruit_id": "FG_QOS_002",
    "fruit_type": "Orange",
    "condition": "fresh",
    "confidence": 0.98
}

info = client.publish(
    "freshguard/ai/result",
    json.dumps(message),
    qos=1
)

info.wait_for_publish()

print("Message published successfully!")
print("QoS requested: 1")
print("Message ID:", info.mid)
print("Publish completed:", info.is_published())

client.loop_stop()
client.disconnect()

print("QoS test completed!")