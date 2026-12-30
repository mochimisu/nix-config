#!/usr/bin/env python3

import glob
import json
import sys


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: inspect-matter-backup.py <backup-matter-server-dir>", file=sys.stderr)
        return 2

    base = sys.argv[1].rstrip("/")
    for path in sorted(glob.glob(base + "/*.json")) + sorted(glob.glob(base + "/.matter_server/*.json")):
        print("FILE", path)
        try:
            with open(path) as f:
                data = json.load(f)
        except Exception as e:
            print(" ERROR", e)
            print()
            continue

        if isinstance(data, dict):
            print(" keys", sorted(data.keys())[:30])
            for key in ("nodes", "last_node_id", "node_id", "fabric_id", "compressed_fabric_id"):
                if key not in data:
                    continue
                value = data[key]
                if isinstance(value, (list, dict)):
                    print(" ", key, "len", len(value))
                    if isinstance(value, list) and value and isinstance(value[0], dict):
                        print("  first_node_keys", sorted(value[0].keys())[:30])
                else:
                    print(" ", key, value)
        print()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
