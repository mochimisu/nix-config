"""Compare two advertised wired paths for Gaia's paired bedroom presence sensor."""
import argparse
import asyncio
import ipaddress
import os
import re
import runpy
import shutil
import socket
import subprocess
import sys
import time

fleet = runpy.run_path(sys.argv.pop(1))
trial = runpy.run_path(sys.argv.pop(1))
NODE = 715
LABEL = "MBR Presence 2"
IFACE = "enp5s0"
METRIC = 42703


def endpoint(nodes, networks):
    sensor = next((n for n in nodes if n["node_id"] == NODE), None)
    if not sensor or sensor["attributes"].get("0/40/5") != LABEL:
        raise ValueError("Bedroom sensor identity changed.")
    addresses = fleet["addresses"](sensor, networks)
    if len(addresses) != 1 or any(addresses & fleet["addresses"](n, networks)
                                  for n in nodes if n["node_id"] != NODE):
        raise ValueError("Bedroom sensor address is missing or ambiguous.")
    return sensor, addresses.pop()


def wired_path(sensor, dest, networks, table, routers, current):
    attrs = sensor["attributes"]
    # A child can reattach while Gaia still selects the same wired gateway.
    # Compare the advertised IP next hops independently of the radio parent.
    def gateways(model):
        return {str(addr) for b in routers if b.get("modelName") == model
                and int(b["extendedPanIdHex"], 16) == int(attrs["0/53/4"])
                for raw in b["addresses"] if ":" in raw
                for addr in [ipaddress.IPv6Address(raw.partition("%")[0])] if addr.is_link_local}
    advertised = {r.get("gateway") for r in table if r.get("dev") == IFACE and r.get("protocol") == "ra"
                  and any(r.get("dst") == str(net) and ipaddress.IPv6Address(dest) in net for net in networks)}
    options = gateways("DIRIGERA") & advertised
    m3_gateways = gateways("HubM3") & advertised
    if len(options) != 1 or options & m3_gateways or current.get("dev") != IFACE or current.get("gateway") not in m3_gateways:
        raise ValueError("The current route and advertised gateways do not provide the M3 versus DIRIGERA comparison.")
    return options.pop()


def recently_failed():
    # The public availability flag can flip to true during a failed reconnect.
    journal = subprocess.run(["journalctl", "-q", "-u", "podman-matter-server.service", "--since=-6min",
                              "--no-pager", "-o", "cat", "-g", f"@1:{NODE:x}[^a-f0-9]"],
                             capture_output=True, text=True, timeout=8)
    failed = False
    for raw in journal.stdout.splitlines():
        line = re.sub(r"\x1b\[[0-9;]*m", "", raw.partition("payload:")[0])
        if "Failed to establish subscription" in line or "is offline" in line:
            failed = True
        elif ("I/SubscribeResponse" in line or "Subscription successful" in line
              or ("I/StatusResponse" in line and "subId:" in line and "status: Success" in line)):
            failed = False
    return failed


async def main(check):
    if socket.gethostname() != "gaia":
        raise ValueError("Run on Gaia.")
    routes = fleet["routes"]
    nodes = fleet["inventory"]()
    table = routes("show")
    networks = fleet["shared_prefixes"](table)
    sensor, dest = endpoint(nodes, networks)
    host = dest + "/128"
    if routes("show", "exact", host):
        raise ValueError("An exact route already exists. Skipping the trial.")
    routers = await trial["request"]("get_thread_border_routers", {})
    current = routes("get", dest)[0]
    gateway = wired_path(sensor, dest, networks, table, routers, current)
    available = (await trial["request"]("get_node", {"node_id": NODE})).get("available")
    if available is not False and not recently_failed():
        print("Bedroom sensor has recovered. Skipping the trial.")
        return
    if check:
        print("Paired sensor, recent outage, M3 path, and alternate DIRIGERA route verified.")
        return
    ip = shutil.which("ip")
    command = ([] if os.geteuid() == 0 else ["/run/wrappers/bin/sudo", "-n", "--"]) + [ip, "-6", "route"]
    selector = [host, "via", gateway, "dev", IFACE, "metric", str(METRIC), "proto", "static"]
    def own(r):
        return r.get("gateway") == gateway and r.get("dev") == IFACE and r.get("metric") == METRIC and r.get("protocol") == "static"
    since = time.time()
    started = time.monotonic()
    subprocess.run([*command, "add", *selector, "src", current["prefsrc"], "expires", "600"], check=True)
    if not any(own(r) and 0 < float(r.get("expires", 0)) <= 600 for r in routes("show", "exact", host)):
        subprocess.run([*command, "del", *selector], check=True)
        raise ValueError("Kernel route expiry unconfirmed. Removed the trial route.")
    print("Bedroom-only DIRIGERA route active for ten minutes.", flush=True)
    try:
        result = await trial["request"]("read_attribute", {"node_id": NODE, "attribute_path": "0/40/5"}, timeout=20)
        print("Authenticated sensor identity confirmed:", result.get("0/40/5") == LABEL, flush=True)
    except (TimeoutError, RuntimeError, OSError):
        print("Authenticated identity read did not complete.", flush=True)
    await asyncio.sleep(max(0, 601 - (time.monotonic() - started)))
    established, report = trial["subscription_evidence"](NODE, since)
    print("New subscription:", established, "acknowledged data report:", report)
    while any(own(r) for r in routes("show", "exact", host)) and time.monotonic() - started < 665:
        await asyncio.sleep(2)
    print("Trial route removed:", not any(own(r) for r in routes("show", "exact", host)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    try:
        asyncio.run(main(parser.parse_args().check))
    except (ValueError, RuntimeError, OSError, subprocess.SubprocessError) as error:
        sys.exit(type(error).__name__ if isinstance(error, subprocess.SubprocessError) else str(error))
