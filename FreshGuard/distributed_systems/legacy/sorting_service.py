import paho.mqtt.client as mqtt
import json

BROKER = "localhost"
PORT = 1883

INPUT_TOPIC = "freshguard/ai/result"
OUTPUT_TOPIC = "freshguard/sorting/command"
DATABASE_TOPIC = "freshguard/decision"


def on_connect(client, userdata, flags, reason_code, properties):
    print("Sorting Service Connected!")
    client.subscribe(INPUT_TOPIC)
    print(f"Listening to: {INPUT_TOPIC}")


def on_message(client, userdata, msg):
    try:
        data = json.loads(msg.payload.decode())

        fruit_id = data["fruit_id"]
        fruit_type = data["fruit_type"]
        condition = data["condition"]
        confidence = float(data["confidence"])

        # Keep the same ID when a message is delivered more than once
        inspection_id = data.get("inspection_id") or fruit_id

        if condition == "spoiled":
            destination = "REJECT_BIN"
        elif condition == "fresh":
            destination = "ACCEPT_BIN"
        else:
            destination = "REVIEW_BIN"

        sorting_command = {
            "inspection_id": inspection_id,
            "fruit_id": fruit_id,
            "condition": condition,
            "destination": destination
        }

        database_record = {
            "inspection_id": inspection_id,
            "product_id": fruit_id,
            "product_name": fruit_type,
            "freshness_score": round(confidence * 100),
            "decision": destination
        }

        client.publish(
            OUTPUT_TOPIC,
            json.dumps(sorting_command),
            qos=1
        )

        client.publish(
            DATABASE_TOPIC,
            json.dumps(database_record),
            qos=1
        )

        print("\nSorting Decision:")
        print(json.dumps(sorting_command, indent=4))

        print("\nDatabase Record Sent:")
        print(json.dumps(database_record, indent=4))

    except (KeyError, ValueError, json.JSONDecodeError) as error:
        print("Error processing inspection:", error)


client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-sorting-service"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect(BROKER, PORT, 60)

print("Sorting Service is running...")
client.loop_forever()