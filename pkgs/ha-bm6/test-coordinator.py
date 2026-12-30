import ast
import asyncio
import re
import sys
import time
import unittest
from pathlib import Path
from types import SimpleNamespace as NS
from unittest.mock import patch

COORDINATOR = Path(sys.argv.pop(1))


class CoordinatorTests(unittest.TestCase):
    def test_coordinator_records_each_success_only(self):
        tree = ast.parse(COORDINATOR.read_text())
        method = next(
            n
            for n in ast.walk(tree)
            if isinstance(n, ast.AsyncFunctionDef) and n.name == "_async_update_data"
        )
        ns = {
            name: name for name in set(re.findall(r"\b(?:KEY|CONF)_[A-Z_]+\b", ast.unparse(method)))
        }
        real = NS(
            Voltage=12.8,
            Temperature=24,
            Percent=100,
            State=0,
            RapidAcceleration=0,
            RapidDeceleration=0,
        )

        class Connector:
            def __init__(self, **kw):
                pass

            async def get_data(self):
                return NS(RealTime=real, Advertisement=NS(RSSI=-70, Scanner="proxy"))

        ns.update(
            BM6Connector=Connector,
            convert_temperature=lambda v, u: v,
            time=time,
            BM6DeviceError=ValueError,
            UpdateFailed=RuntimeError,
            _LOGGER=NS(error=lambda *a: None),
        )
        exec(compile(ast.Module(body=[method], type_ignores=[]), "coordinator", "exec"), ns)
        bounds = NS(min=0, max=100)
        battery = NS(
            update=lambda *a: None,
            percent=100,
            state=NS(value="ok"),
            range=NS(dvr=bounds, cvr=bounds, sod=bounds, soc=bounds),
            info=NS(state_algorithm=NS(value="by_device")),
        )
        obj = NS(
            hass=None,
            device_address="test",
            config_entry=NS(
                data={
                    "CONF_VOLTAGE_OFFSET": 0,
                    "CONF_TEMPERATURE_OFFSET": 0,
                    "CONF_TEMPERATURE_UNIT": "C",
                }
            ),
            _battery=battery,
        )
        with patch("time.time", side_effect=[1000, 1001]):
            a = asyncio.run(ns["_async_update_data"](obj))
            b = asyncio.run(ns["_async_update_data"](obj))
        self.assertEqual(a["last_successful_read"], 1000)
        self.assertEqual(b["last_successful_read"], 1001)
        with (
            patch.object(Connector, "get_data", side_effect=ValueError("offline")),
            patch("time.time") as clock,
        ):
            with self.assertRaises(RuntimeError):
                asyncio.run(ns["_async_update_data"](obj))
            clock.assert_not_called()


unittest.main()
