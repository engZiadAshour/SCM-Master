import asyncio
import websockets

async def test_connection():
    uri = "ws://localhost:8765"

    try:
        async with websockets.connect(uri) as websocket:
            print("Connected to FreshGuard WebSocket!")

            message = await asyncio.wait_for(
                websocket.recv(),
                timeout=60
            )

            print("Received event:", message)

    except asyncio.TimeoutError:
        print("Connected successfully, but no event received yet.")

    except Exception as e:
        print("Connection error:", e)

asyncio.run(test_connection())