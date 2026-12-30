import asyncio
import json
from unittest.mock import AsyncMock

from matter_client import _call, _mac_from_attrs


async def check():
    ws = AsyncMock()
    ws.recv.side_effect = ['{"event":"updated"}', '{"message_id":"other"}',
                           '{"message_id":"start","result":[]}']
    response = await _call(ws, "start", "start_listening")
    assert response["result"] == []
    assert json.loads(ws.send.call_args.args[0]) == {
        "command": "start_listening", "message_id": "start", "args": {}
    }


asyncio.run(check())
assert _mac_from_attrs({}) is None
assert _mac_from_attrs({"0/51/0": [{"4": "AAECAwQF"}]}) == "00:01:02:03:04:05"
