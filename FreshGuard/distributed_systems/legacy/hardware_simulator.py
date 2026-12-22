import paho.mqtt.client as mqtt
import json

BROKER = "localhost"
PORT = 1883

TOPIC = "freshguard/sorting/command"


def on_connect(client, userdata, flags, reason_code, properties):
    print("Hardware Simulator Connected!")
    client.subscribe(TOPIC)
    print("Waiting for sorting commands...")


def on_message(client, userdata, msg):
    data = json.loads(msg.payload.decode())

    fruit_id = data["fruit_id"]
    destination = data["destination"]

    print("\n========== HARDWARE SIMULATION ==========")
    print("Fruit ID:", fruit_id)

    if destination == "ACCEPT_BIN":
        print("Conveyor Action: Moving to ACCEPT BIN")
        print("Motor Status: FORWARD")

    elif destination == "REJECT_BIN":
        print("Conveyor Action: Moving to REJECT BIN")
        print("Motor Status: REVERSE")

    elif destination == "REVIEW_BIN":
        print("Conveyor Action: Stopping for Manual Inspection")
        print("Motor Status: STOP")

    else:
        print("Unknown destination!")

    print("=========================================")


client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="freshguard-hardware-simulator"
)

client.on_connect = on_connect
client.on_message = on_message

client.connect(BROKER, PORT, 60)

print("Hardware Simulator is running...")
client.loop_forever()