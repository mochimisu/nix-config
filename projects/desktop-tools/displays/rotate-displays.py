"""Identify physical displays from Xrandr EDID, never Wayland connector names."""
import hashlib
import re
import subprocess
import sys

PORTRAIT = "@portrait@"
PRIMARY = "@primary@"


def connected_edids(text):
    outputs = {}
    current = None
    collecting = False
    for line in text.splitlines():
        heading = re.match(r"^(\S+) (connected|disconnected)\b", line)
        if heading:
            current = heading[1] if heading[2] == "connected" else None
            collecting = False
        elif current and line.strip() == "EDID:":
            outputs[current] = ""
            collecting = True
        elif collecting:
            value = line.strip()
            if re.fullmatch(r"[0-9a-fA-F]{32}", value):
                outputs[current] += value
            else:
                collecting = False
    return {name: hashlib.sha256(bytes.fromhex(data)[:128]).hexdigest()
            for name, data in outputs.items() if len(data) >= 256}


def arguments(outputs):
    portrait = [name for name, fingerprint in outputs.items() if fingerprint == PORTRAIT]
    primary = [name for name, fingerprint in outputs.items() if fingerprint == PRIMARY]
    # Do nothing on absent/ambiguous identity rather than rotating another panel.
    if len(portrait) != 1:
        return []
    args = ["--output", portrait[0], "--rotate", "left"]
    if len(primary) == 1:
        args += ["--right-of", primary[0], "--output", primary[0], "--rotate", "normal", "--primary"]
    return args


def main():
    try:
        result = subprocess.run(["@xrandr@", "--props"], check=True, capture_output=True, text=True, timeout=5)
        args = arguments(connected_edids(result.stdout))
        if not args:
            print("SDDM: portrait EDID absent or ambiguous; keeping display defaults", file=sys.stderr)
            return
        print("SDDM: applying verified display layout: " + " ".join(args), file=sys.stderr)
        subprocess.run(["@xrandr@", *args], check=True, timeout=5)
    except (OSError, subprocess.SubprocessError, ValueError) as error:
        # Appearance failure must not prevent the login screen from starting.
        print(f"SDDM: display setup skipped: {error}", file=sys.stderr)


if __name__ == "__main__":
    main()
