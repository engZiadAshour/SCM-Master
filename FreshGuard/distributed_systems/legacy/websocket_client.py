import asyncio
import websockets
import logging

WEBSOCKET_URL = "ws://localhost:8765"

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)


async def connect_to_server():
    retry_delay = 2
    max_retry_delay = 30

    while True:
        try:
            logging.info("Connecting to FreshGuard...")

            async with websockets.connect(WEBSOCKET_URL) as websocket:
                logging.info("Connected successfully!")

                retry_delay = 2

                async for message in websocket:
                    print("Received Event:", message)

        except Exception as error:
            logging.warning("Connection lost: %s", error)

        logging.info("Reconnecting in %s seconds...", retry_delay)

        await asyncio.sleep(retry_delay)

        retry_delay = min(retry_delay * 2, max_retry_delay)


if __name__ == "__main__":
    try:
        asyncio.run(connect_to_server())
    except KeyboardInterrupt:
        print("Client stopped.")