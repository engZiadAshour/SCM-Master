import sqlite3

conn = sqlite3.connect("freshguard.db")
cursor = conn.cursor()

cursor.execute("""
SELECT product_id, inspection_id, COUNT(*)
FROM inspections
WHERE inspection_id = ?
GROUP BY inspection_id
""", ("TEST_DUPLICATE_001",))

result = cursor.fetchall()

print("\nDuplicate Check Result:")
print(result)

conn.close()