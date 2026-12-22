import json
import paho.mqtt.client as mqtt

def on_connect(client, userdata, flags, reason_code, properties):
    print("Connected to FreshGuard MQTT Broker!")
    client.subscribe("freshguard/inspection")

def on_message(client, userdata, msg):
    data = json.loads(msg.payload.decode())

    print("\n===== NEW PRODUCT INSPECTION =====")
    print("Product ID:", data["product_id"])
    print("Product:", data["product_name"])
    print("Freshness:", data["freshness_score"])
    print("Status:", data["status"])
    print("Time:", data["timestamp"])
    print("==================================")

client = mqtt.Client(
    callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-consumer"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect("localhost", 1883, 60)

print("FreshGuard Consumer Started...")
client.loop_forever()