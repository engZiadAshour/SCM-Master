import sqlite3

conn = sqlite3.connect("freshguard.db")
cursor = conn.cursor()

cursor.execute("""
SELECT product_id, inspection_id, product_name,
       decision, timestamp
FROM inspections
WHERE inspection_id LIKE 'WS_TEST_%'
ORDER BY timestamp DESC
LIMIT 5
""")

rows = cursor.fetchall()

print("\n===== WEBSOCKET TEST DATABASE RESULTS =====")

if rows:
    for row in rows:
        print(row)
else:
    print("No matching records found.")

conn.close()