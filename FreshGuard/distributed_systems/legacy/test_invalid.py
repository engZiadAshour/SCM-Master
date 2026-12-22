import json
import paho.mqtt.client as mqtt

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-invalid-test"
)

client.connect("localhost", 1883, 60)

invalid_messages = [
    '{"fruit_id": "FG100"}',
    '{"fruit_id": "FG101", "fruit_type": "Apple", "condition": "spoiled"}',
    'This is not JSON'
]

for message in invalid_messages:
    client.publish(
        "freshguard/ai/result",
        message,
        qos=1
    )
    print("Invalid message sent:", message)

client.disconnect()
print("Invalid message test completed!")