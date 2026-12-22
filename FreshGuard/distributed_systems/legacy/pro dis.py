import json
import random
import time
from datetime import datetime
import paho.mqtt.client as mqtt

# Connect to MQTT Broker
client = mqtt.Client(
    callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-producer"
)

client.connect("localhost", 1883, 60)
client.loop_start()

products = ["Tomato", "Apple", "Orange", "Potato", "Banana"]

def inspect_product():
    product = random.choice(products)
    freshness = random.randint(0, 100)

    if freshness >= 70:
        status = "Fresh"
    elif freshness >= 40:
        status = "Warning"
    else:
        status = "Spoiled"

    data = {
        "product_id": random.randint(1000, 9999),
        "product_name": product,
        "freshness_score": freshness,
        "status": status,
        "timestamp": datetime.now().isoformat()
    }

    return data

try:
    print("FreshGuard MQTT Producer Started!")

    while True:
        result = inspect_product()

        message = json.dumps(result)

        client.publish("freshguard/inspection", message)

        print("\nPublished:", message)

        time.sleep(3)

except KeyboardInterrupt:
    print("Producer stopped.")

finally:
    client.loop_stop()
    client.disconnect()