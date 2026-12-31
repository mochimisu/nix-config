import argparse
import asyncio
import ipaddress
import json
import os
import re
import socket
import subprocess
import sys
import time
from shutil import which

import websockets


SWITCHES = {"pantry": (701, "Pantry Light"), "bathroom": (630, "MBR Bathroom Main")}
WS = os.getenv("MATTER_WS_URL", "ws://127.0.0.1:5580/ws")
RECOVERY_METRIC = 42701


async def request(command, args, timeout=10):
    async with asyncio.timeout(timeout):
        async with websockets.connect(WS, max_size=8_000_000) as connection:
            await connection.recv()
            await connection.send(json.dumps({"message_id": "pantry-trial", "command": command, "args": args}))
            async for raw in connection:
                response = json.loads(raw)
                if response.get("message_id") == "pantry-trial":
                    if "error_code" in response or "error" in response:
                        raise RuntimeError(f"{command} failed")
                    return response["result"]


def routes(*args):
    return json.loads(subprocess.check_output(["ip", "-j", "-6", "route", *args]))


def trial_route_present(host, source):
    return any(r.get("dev") == "wpan0" and r.get("metric") == 91
               and r.get("protocol") == "static" and r.get("prefsrc") == source
               for r in routes("show", "exact", host))


def subscription_evidence(node_id, since):
    # Keep controller message headers on Gaia; return only the two evidence flags.
    answer = subprocess.run(
        ["journalctl", "-q", "-u", "podman-matter-server.service", "--no-pager",
         "-o", "cat", "--since", f"@{since:.6f}", "-g", f"@1:{node_id:x}[^a-f0-9]"],
        capture_output=True, text=True, timeout=8,
    )
    established = report = False
    for raw in answer.stdout.splitlines():
        header = re.sub(r"\x1b\[[0-9;]*m", "", raw).split("payload:", 1)[0]
        if "Message «" in header and "I/SubscribeResponse" in header:
            established = True
        if ("Message »" in header and "I/StatusResponse" in header and "subId:" in header
                and re.search(r"\bstatus: Success\b", header) and re.search(r"\b(?:attr|ev):", header)
                and "empty" not in header):
            report = True
    return established, report


async def trial():
    if socket.gethostname() != "gaia":
        raise RuntimeError("This trial is for Gaia")
    parser = argparse.ArgumentParser()
    parser.add_argument("--switch", choices=SWITCHES, default="pantry")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true")
    mode.add_argument("--recover-if-offline", action="store_true")
    options = parser.parse_args()
    if options.recover_if_offline and options.switch != "pantry":
        raise RuntimeError("Automatic recovery has only been validated for the pantry")
    node_id, label = SWITCHES[options.switch]
    args = {"node_id": node_id}
    node = await request("get_node", args)
    attrs = node["attributes"]
    if (attrs.get("0/40/5"), attrs.get("0/40/1"), attrs.get("0/40/3")) != (label, "Inovelli", "VTM31-SN"):
        raise RuntimeError("Switch identity does not match the trial")
    if options.recover_if_offline and node.get("available") is not False:
        if not any(r.get("metric") == RECOVERY_METRIC for r in routes("show", "dev", "wpan0")):
            return
    local = [ipaddress.IPv6Network(r["dst"]) for r in routes("show", "dev", "wpan0")
             if r.get("dst", "").startswith("fd") and r["dst"].endswith("/64")]
    advertised = await request("get_node_ip_addresses", {**args, "prefer_cache": True})
    candidates = {ip for addr in advertised if ":" in addr
                  for ip in [ipaddress.IPv6Address(addr)] if any(ip in network for network in local)}
    if len(candidates) != 1:
        raise RuntimeError("Cannot identify one switch address on the local Thread prefix")
    dest = str(candidates.pop())
    host = dest + "/128"
    entries = routes("show", "exact", host)
    renew = (options.recover_if_offline and len(entries) == 1 and entries[0].get("dev") == "wpan0"
             and entries[0].get("metric") == RECOVERY_METRIC and entries[0].get("protocol") == "static"
             and "expires" in entries[0])
    if entries and not renew:
        if options.recover_if_offline:
            return
        raise RuntimeError("An exact route already exists; leaving it in place")
    if not renew and routes("get", dest)[0]["dev"] != "enp5s0":
        raise RuntimeError("Switch is no longer using the Ethernet path")
    source = routes("get", dest, "oif", "wpan0")[0]["prefsrc"]
    if not any(ipaddress.IPv6Address(source) in network and ipaddress.IPv6Address(dest) in network for network in local):
        raise RuntimeError("Unexpected local Thread source")
    if options.check:
        print(f"Verified {label} identity, Ethernet path, local Thread path, and absence of an existing host route.")
        return
    if options.recover_if_offline:
        ping = ["ping", "-6", "-n", "-c", "1", "-W", "3"]
        # Exit 1 means no reply. A failed probe program must not authorize a route.
        normal_path = ["-I", "enp5s0"] if renew else []
        if subprocess.run([*ping, *normal_path, dest], stdout=subprocess.DEVNULL).returncode != 1:
            return
        if subprocess.run([*ping, "-I", "wpan0", dest], stdout=subprocess.DEVNULL).returncode != 0:
            return
        if not renew and (await request("get_node", args)).get("available") is not False:
            return
    sudo = [] if os.geteuid() == 0 else ["/run/wrappers/bin/sudo", *([] if sys.stdin.isatty() else ["-n"]), "--"]
    metric = RECOVERY_METRIC if options.recover_if_offline else 91
    selector = [host, "dev", "wpan0", "metric", str(metric), "proto", "static"]
    ip_route = [*sudo, which("ip"), "-6", "route"]
    since = time.time()
    subprocess.run([*ip_route, "change" if renew else "add", *selector,
                    "src", source, "expires", "600"], check=True)
    entries = routes("show", "exact", host)
    if not any(r.get("dev") == "wpan0" and r.get("metric") == metric
               and 0 < float(r.get("expires", 0)) <= 600 for r in entries):
        subprocess.run([*ip_route, "del", *selector], check=True)
        raise RuntimeError("Kernel expiry was not confirmed; trial route removed")
    print(f"{label} route active for ten minutes.", flush=True)
    if options.recover_if_offline:
        return
    started = time.monotonic()
    available = established = report = False
    while time.monotonic() - started < 570:
        await asyncio.sleep(10)
        if not trial_route_present(host, source):
            break
        try:
            available = (await request("get_node", args)).get("available") is True
        except (TimeoutError, RuntimeError, OSError):
            continue
        if available:
            established, report = subscription_evidence(node_id, since)
            if established and report:
                break
    try:
        if trial_route_present(host, source) and routes("get", dest)[0]["dev"] == "wpan0":
            result = await request("read_attribute", {**args, "attribute_path": "0/40/5"}, timeout=20)
            print(f"Authenticated {label} read:", "confirmed" if result.get("0/40/5") == label else "unconfirmed", flush=True)
    except (TimeoutError, RuntimeError, OSError):
        print(f"Authenticated {label} read did not complete.", flush=True)
    established, report = subscription_evidence(node_id, since)
    print("Controller availability:", available, "new subscription:", established,
          "fresh nonempty subscription report acknowledged:", report, flush=True)
    await asyncio.sleep(max(0, 604 - (time.monotonic() - started)))
    # Kernel removal can lag expiry. Another service can also acquire its own
    # lease for this host after expiry. Observe only the trial's route.
    deadline = time.monotonic() + 60
    while trial_route_present(host, source):
        if time.monotonic() >= deadline:
            print("Trial route still listed after expiry deadline; removal unconfirmed.", flush=True)
            return
        await asyncio.sleep(2)
    print("Trial route expired: True", flush=True)


if __name__ == "__main__":
    try:
        asyncio.run(trial())
    except subprocess.CalledProcessError:
        sys.exit("System command failed. Check the error above.")
    except (RuntimeError, TimeoutError, OSError) as error:
        sys.exit(str(error) or type(error).__name__)
