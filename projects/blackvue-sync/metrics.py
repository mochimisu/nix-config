"""Status and inventory helpers for the BlackVue sync worker."""
import datetime as dt
import json
import os
import re
import sys
import tempfile


def previous():
    try:
        with open(sys.argv[1], encoding="utf-8") as f:
            data = json.load(f)
        if not isinstance(data, dict):
            data = {}
    except (OSError, ValueError):
        data = {}
    for field in ("last_success", "pending_count", "latest_synced_footage",
                  "sync_speed_mib_s", "local_recordings_range", "dashcam_recordings_range"):
        value = data.get(field)
        if value is None:
            value = -1 if field == "pending_count" else ""
        print(str(value).replace("\n", " "))


def write_status():
    status_file = os.environ["STATUS_FILE"]
    directory = os.path.dirname(status_file)
    os.makedirs(directory, exist_ok=True)

    payload = {
        "connected": os.environ["CONNECTED"].lower() == "true",
        "sync_status": os.environ["SYNC_STATUS"],
        "last_attempt": os.environ["LAST_ATTEMPT"],
        "last_success": os.environ["LAST_SUCCESS"] or None,
        "pending_count": int(os.environ["PENDING_COUNT"]),
        "last_error": os.environ["LAST_ERROR"] or None,
        "latest_synced_footage": os.environ["LATEST_SYNCED_FOOTAGE"] or None,
        "sync_speed_mib_s": (
            None if os.environ["SYNC_SPEED_MIB_S"] == "" else float(os.environ["SYNC_SPEED_MIB_S"])
        ),
        "local_recordings_range": os.environ["LOCAL_RECORDINGS_RANGE"] or None,
        "dashcam_recordings_range": os.environ["DASHCAM_RECORDINGS_RANGE"] or None,
    }

    fd, tmp_path = tempfile.mkstemp(dir=directory, prefix=".blackvue-status.", text=True)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(payload, f, sort_keys=True)
            f.write("\n")
        os.chmod(tmp_path, 0o644)
        os.replace(tmp_path, status_file)
    finally:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)


def inventory():
    vod_path, destination, keep_days, api_format = (
        sys.argv[1],
        sys.argv[2],
        int(sys.argv[3]),
        sys.argv[4],
    )
    cutoff_date = dt.date.today() - dt.timedelta(days=keep_days)
    recording_re = re.compile(
        r"^(?P<filename>(?P<base>\d{8}_\d{6})_[A-Z][A-Z][LS]?\.mp4)$"
    )

    pending = 0
    earliest = None
    latest = None
    if api_format == "modern":
        with open(vod_path, "r", encoding="utf-8") as f:
            payload = json.load(f)
        filenames = [entry["filename"] for entry in payload["filelist"]]
    else:
        legacy_re = re.compile(r"^n:/Record/(?P<filename>.*\.mp4),s:\d+$")
        filenames = []
        with open(vod_path, "r", encoding="utf-8") as f:
            for raw_line in f:
                if match := legacy_re.match(raw_line.strip()):
                    filenames.append(match.group("filename"))

    for filename in filenames:
        match = recording_re.match(filename)
        if match is None:
            continue

        base = match.group("base")
        if earliest is None or base < earliest:
            earliest = base
        if latest is None or base > latest:
            latest = base

        file_date = dt.date(
            int(base[0:4]),
            int(base[4:6]),
            int(base[6:8]),
        )
        if file_date < cutoff_date:
            continue

        group = f"{base[0:4]}-{base[4:6]}-{base[6:8]}"
        local_path = os.path.join(destination, group, filename)
        if not os.path.exists(local_path):
            pending += 1

    print(pending)
    print("" if earliest is None else f"{earliest[0:4]}-{earliest[4:6]}-{earliest[6:8]} to {latest[0:4]}-{latest[4:6]}-{latest[6:8]}")
    print("" if latest is None else f"{latest[0:4]}-{latest[4:6]}-{latest[6:8]}")


def metrics():
    destination = sys.argv[1]
    recording_re = re.compile(r"^\d{8}_\d{6}_[A-Z][A-Z][LS]?\.mp4$")
    earliest = None
    latest = None
    total_size = 0

    for root, _, files in os.walk(destination):
        for filename in files:
            if not recording_re.match(filename):
                continue
            path = os.path.join(root, filename)
            base = filename[0:8]
            try:
                size = os.path.getsize(path)
            except OSError:
                continue

            total_size += size
            if earliest is None or base < earliest:
                earliest = base
            if latest is None or filename > latest:
                latest = filename

    print("" if earliest is None or latest is None else f"{earliest[0:4]}-{earliest[4:6]}-{earliest[6:8]} to {latest[0:4]}-{latest[4:6]}-{latest[6:8]}")
    print(latest or "")
    print(total_size)


def speed():
    ingress = int(sys.argv[1] or "0")
    started = int(sys.argv[2] or "0")
    current = int(sys.argv[3] or "0")
    elapsed = max(current - started, 1)
    speed = ingress / elapsed / (1024 * 1024)
    print(f"{speed:.2f}")


def transfer_speed():
    size_before = int(sys.argv[1] or "0")
    size_after = int(sys.argv[2] or "0")
    started = int(sys.argv[3] or "0")
    finished = int(sys.argv[4] or "0")
    elapsed = max(finished - started, 1)
    delta = max(size_after - size_before, 0)
    speed = delta / elapsed / (1024 * 1024)
    print(f"{speed:.2f}")


def error_summary():
    with open(sys.argv[1], "r", encoding="utf-8", errors="replace") as f:
        lines = [line.strip() for line in f if line.strip()]

    summary = " | ".join(lines[-10:])
    print(summary[:4000])

if __name__ == "__main__":
    commands = {fn.__name__: fn for fn in (
        previous, write_status, inventory, metrics, speed, transfer_speed, error_summary
    )}
    commands[sys.argv.pop(1)]()
