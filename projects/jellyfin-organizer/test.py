import json
from pathlib import Path
import subprocess
import sys
import tempfile

with tempfile.TemporaryDirectory() as root:
    src, dst, manifest = (Path(root) / name for name in ("downloads", "library", "manifest.json"))
    cmd = [sys.argv[1], "--source", src, "--target", dst, "--manifest", manifest]
    src.mkdir()
    first = src / "Example.2024.mkv"
    first.write_bytes(b"one")
    second = src / "Example (2024).mkv"
    second.write_bytes(b"two")
    scans = [subprocess.Popen(cmd) for _ in range(3)]
    assert [p.wait() for p in scans] == [0, 0, 0]
    data = json.loads(manifest.read_text())
    a, b = (Path(data[str(path)]["target"]) for path in (first, second))
    assert a.samefile(first) and b.samefile(second) and a != b
    a.unlink()
    a.write_bytes(b"unrelated")
    first.unlink()
    second.unlink()
    subprocess.run(cmd, check=True)
    assert a.read_bytes() == b"unrelated" and not b.exists()
    assert json.loads(manifest.read_text()) == {}

    first.write_bytes(b"original")
    subprocess.run(cmd, check=True)
    old = Path(json.loads(manifest.read_text())[str(first)]["target"])
    replacement = src / "replacement.tmp"
    replacement.write_bytes(b"changed")
    replacement.replace(first)
    subprocess.run(cmd, check=True)
    updated = Path(json.loads(manifest.read_text())[str(first)]["target"])
    assert updated.samefile(first) and not old.exists()
    assert a.read_bytes() == b"unrelated"
    subprocess.run(cmd, check=True)
    assert len(list(dst.rglob("*.mkv"))) == 2
