import psutil
import time

print("FreshGuard Resource Monitoring Started")
print("Monitoring CPU and RAM for 30 seconds...\n")

cpu_readings = []
ram_readings = []

for i in range(30):
    cpu = psutil.cpu_percent(interval=1)
    ram = psutil.virtual_memory().percent

    cpu_readings.append(cpu)
    ram_readings.append(ram)

    print(
        f"Second {i + 1}: "
        f"CPU = {cpu}% | RAM = {ram}%"
    )

print("\n===== FINAL RESULTS =====")

print(
    "Average CPU Usage:",
    round(sum(cpu_readings) / len(cpu_readings), 2), "%"
)

print(
    "Maximum CPU Usage:",
    max(cpu_readings), "%"
)

print(
    "Average RAM Usage:",
    round(sum(ram_readings) / len(ram_readings), 2), "%"
)

print(
    "Maximum RAM Usage:",
    max(ram_readings), "%"
)

print("\nMonitoring Completed!")