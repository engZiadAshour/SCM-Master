import paho.mqtt.client as mqtt
import json
import csv
import os
from datetime import datetime

BROKER = "localhost"
PORT = 1883
TOPIC = "freshguard/sorting/command"

CSV_FILE = "sorting_records.csv"


def save_record(data):
    file_exists = os.path.isfile(CSV_FILE)

    with open(CSV_FILE, "a", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)

        if not file_exists:
            writer.writerow([
                "Time",
                "Fruit ID",
                "Condition",
                "Destination"
            ])

        writer.writerow([
            datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            data["fruit_id"],
            data["condition"],
            data["destination"]
        ])


def on_connect(client, userdata, flags, reason_code, properties):
    print("Sorting Logger Connected!")
    client.subscribe(TOPIC)
    print("Listening for sorting records...")


def on_message(client, userdata, msg):
    data = json.loads(msg.payload.decode())

    save_record(data)

    print("\nRecord Saved Successfully!")
    print("Fruit ID:", data["fruit_id"])
    print("Condition:", data["condition"])
    print("Destination:", data["destination"])


client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-sorting-logger"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect(BROKER, PORT, 60)

print("Sorting Logger is running...")
client.loop_forever()