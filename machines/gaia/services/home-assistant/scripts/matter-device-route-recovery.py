"""Recover individual paired Thread nodes on Gaia using bounded, expiring host routes."""
import argparse
import base64
import ipaddress
import json
import os
import socket
import subprocess
import time
from collections import Counter, defaultdict
from pathlib import Path

from websockets.sync.client import connect

WS = os.getenv("MATTER_WS_URL", "ws://127.0.0.1:5580/ws")
FLEET_METRIC = 42702
PANTRY_METRIC = 42701
LEASE_SECONDS = 1200
CHECK_INTERVAL = 240
BATCH_SIZE = 4
STATE = Path("/run/matter-device-route-recovery/checks.json")


def request(command, args):
    with connect(WS, open_timeout=5, close_timeout=1,
                 max_size=16_000_000) as ws:
        ws.recv(timeout=5)
        ws.send(json.dumps({"message_id": "route-inventory", "command": command, "args": args}))
        reply = json.loads(ws.recv(timeout=10))
    if reply.get("message_id") != "route-inventory" or not isinstance(reply.get("result"), list):
        raise RuntimeError(f"Matter {command} unavailable")
    return reply["result"]


def inventory():
    return request("get_nodes", {})


def is_thread(node):
    attrs = node.get("attributes", {})
    return "0/53/1" in attrs or any(i.get("7") == 4 for i in attrs.get("0/51/0") or [])


def resolved_address(node_id, networks):
    found = set()
    for raw in request("get_node_ip_addresses", {"node_id": node_id, "prefer_cache": True}):
        try:
            addr = ipaddress.IPv6Address(raw.split("%", 1)[0])
        except (AttributeError, ValueError):
            continue
        if any(addr in net for net in networks):
            found.add(str(addr))
    return found.pop() if len(found) == 1 else None


def routes(*args):
    return json.loads(subprocess.check_output(["ip", "-j", "-6", "route", *args], timeout=4))


def shared_prefixes(table):
    local = {r["dst"] for r in table if r.get("dev") == "wpan0" and r.get("dst", "").startswith("fd")
             and r["dst"].endswith("/64")}
    advertised = {r["dst"] for r in table if r.get("dev") == "enp5s0" and r.get("protocol") == "ra"
                  and r.get("gateway")}
    return [ipaddress.IPv6Network(net) for net in local & advertised]


def addresses(node, networks):
    found = set()
    for iface in node.get("attributes", {}).get("0/51/0") or []:
        for encoded in iface.get("6") or []:
            try:
                addr = ipaddress.IPv6Address(base64.b64decode(encoded, validate=True))
            except (TypeError, ValueError):
                continue
            if any(addr in net for net in networks):
                found.add(str(addr))
    return found


def owned(entry, node_id):
    metrics = (FLEET_METRIC, PANTRY_METRIC) if node_id == 701 else (FLEET_METRIC,)
    return (entry.get("dev") == "wpan0" and entry.get("metric") in metrics
            and entry.get("protocol") == "static" and "expires" in entry)


def candidates(nodes, table, nets, resolved):
    owners = defaultdict(set)
    by_node = {}
    for n in nodes:
        node_id = n["node_id"]
        by_node[node_id] = addresses(n, nets)
        fallback = resolved.get(str(node_id))
        if not by_node[node_id] and fallback and any(ipaddress.IPv6Address(fallback) in net for net in nets):
            by_node[node_id].add(fallback)
        for addr in by_node[node_id]:
            owners[addr].add(node_id)
    exact = defaultdict(list)
    for r in table:
        dest = r.get("dst", "").removesuffix("/128")
        if dest in owners:
            exact[dest].append(r)
    result = {}
    for n in nodes:
        node_id = n["node_id"]
        if not is_thread(n):
            continue
        if not by_node[node_id] and n.get("available") is False:
            result[node_id] = None
        if len(by_node[node_id]) != 1:
            continue
        addr, = by_node[node_id]
        entries = exact[addr]
        if len(owners[addr]) != 1 or (entries and (len(entries) != 1 or not owned(entries[0], node_id))):
            continue
        if n.get("available") is False or entries:
            result[node_id] = addr
    return result


def probe(dest, interface):
    options = ["-I", interface] if interface else []
    return subprocess.run(["ping", "-6", "-n", "-c", "1", "-W", "3", *options, dest],
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5).returncode


def recover(node_id, dest, nets, preview, resolved):
    host = dest + "/128"
    entries = routes("show", "exact", host)
    if entries and (len(entries) != 1 or not owned(entries[0], node_id)):
        return "existing route"
    renew = bool(entries)
    if renew and float(entries[0]["expires"]) > LEASE_SECONDS - CHECK_INTERVAL:
        return "lease current"
    if not renew and routes("get", dest)[0].get("dev") != "enp5s0":
        return "different path"
    source = routes("get", dest, "oif", "wpan0")[0].get("prefsrc")
    if not source or not any(ipaddress.IPv6Address(source) in net and ipaddress.IPv6Address(dest) in net for net in nets):
        return "no local source"
    if probe(dest, "enp5s0" if renew else None) != 1:
        return "normal path answered or probe unavailable"
    if probe(dest, "wpan0") != 0:
        return "local path did not answer"
    if preview:
        return "qualified"
    # Recheck pairing, availability, address ownership and routes after both probes.
    table = routes("show")
    if candidates(inventory(), table, shared_prefixes(table), resolved).get(node_id) != dest:
        return "eligibility changed"
    if routes("show", "exact", host) and not renew:
        return "route appeared"
    if renew:
        current = routes("show", "exact", host)
        if len(current) != 1 or not owned(current[0], node_id) or current[0]["metric"] != entries[0]["metric"]:
            return "lease changed"
    metric = str(entries[0]["metric"] if renew else FLEET_METRIC)
    selector = [host, "dev", "wpan0", "metric", metric, "proto", "static"]
    subprocess.run(["ip", "-6", "route", "change" if renew else "add", *selector,
                    "src", source, "expires", str(LEASE_SECONDS)], check=True, timeout=4)
    if not any(owned(r, node_id) and str(r["metric"]) == metric and
               0 < float(r["expires"]) <= LEASE_SECONDS for r in routes("show", "exact", host)):
        subprocess.run(["ip", "-6", "route", "del", *selector], check=True, timeout=4)
        raise RuntimeError("Kernel lease expiry could not be verified")
    return "renewed" if renew else "installed"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--inventory", action="store_true", help="Report eligibility without probes or changes")
    parser.add_argument("--preview", action="store_true", help="Probe a single batch without writing any routes")
    opts = parser.parse_args()
    if socket.gethostname() != "gaia":
        raise RuntimeError("Gaia only")
    nodes = inventory()
    table = routes("show")
    nets = shared_prefixes(table)
    try:
        state = json.loads(STATE.read_text())
    except (FileNotFoundError, PermissionError):
        if not (opts.inventory or opts.preview) and STATE.exists():
            raise
        state = {}
    paired = {str(n["node_id"]) for n in nodes}
    resolved = {k: v for k, v in state.get("resolved", {}).items() if k in paired}
    targets = candidates(nodes, table, nets, resolved)
    if opts.inventory:
        print(f"Paired: {len(nodes)}, available: {sum(n.get('available') is True for n in nodes)}, "
              f"Thread: {sum(is_thread(n) for n in nodes)}, queued: {len(targets)}, "
              f"need address lookup: {sum(v is None for v in targets.values())}, shared prefixes: {len(nets)}")
        return
    now = time.monotonic()
    history = {str(n): state.get("checks", {}).get(str(n), -CHECK_INTERVAL) for n in targets}
    order = sorted(targets, key=lambda n: (history[str(n)], n))
    results = Counter()
    for node in [n for n in order if now - history[str(n)] >= CHECK_INTERVAL][:BATCH_SIZE]:
        if results:
            time.sleep(2)
        try:
            dest = targets[node]
            if dest is None or str(node) in resolved:
                fresh = resolved_address(node, nets)
                if fresh:
                    resolved[str(node)] = fresh
                else:
                    resolved.pop(str(node), None)
                dest = candidates(nodes, table, nets, resolved).get(node)
                if dest != fresh:
                    dest = None
            if dest:
                results[recover(node, dest, nets, opts.preview, resolved)] += 1
            else:
                results["no unique routable address"] += 1
        except (OSError, subprocess.SubprocessError, RuntimeError, TimeoutError, ValueError) as error:
            print(f"Node {node}: {type(error).__name__}", flush=True)
            results["error"] += 1
        history[str(node)] = time.monotonic()
    if not opts.preview:
        tmp = STATE.with_suffix(".tmp")
        tmp.write_text(json.dumps({"checks": history, "resolved": resolved}))
        os.replace(tmp, STATE)
    if results:
        print("Device path checks:", dict(results), flush=True)


if __name__ == "__main__":
    main()
