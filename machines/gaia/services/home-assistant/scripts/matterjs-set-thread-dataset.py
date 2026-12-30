import asyncio
import json
import os
import sys
import websockets


async def call(ws, message_id, command, args=None):
    await ws.send(json.dumps({
        "message_id": message_id,
        "command": command,
        "args": args or {},
    }))
    while True:
        raw = await ws.recv()
        message = json.loads(raw)
        if message.get("event"):
            continue
        if message.get("message_id") == message_id:
            return message


async def read_server_info(url):
    async with websockets.connect(url, max_size=None) as ws:
        return json.loads(await ws.recv())


async def main():
    url = os.environ["MATTERJS_THREAD_DATASET_WS_URL"]
    dataset = os.environ.get("MATTER_THREAD_DATASET_HEX", "").strip()
    if not dataset:
        print("matterjs-set-thread-dataset: MATTER_THREAD_DATASET_HEX is empty", file=sys.stderr)
        return 2

    async with websockets.connect(url, max_size=None) as ws:
        await ws.recv()
        response = await call(
            ws,
            "set-thread-dataset",
            "set_thread_dataset",
            {"dataset": dataset},
        )
        if "error_code" in response:
            details = response.get("details") or "unknown error"
            print(f"matterjs-set-thread-dataset: failed: {details}", file=sys.stderr)
            return 1

    server_info = await read_server_info(url)
    if not server_info.get("thread_credentials_set"):
        print("matterjs-set-thread-dataset: command completed but thread_credentials_set is still false", file=sys.stderr)
        return 1

    print("matterjs-set-thread-dataset: thread_credentials_set=true")
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
