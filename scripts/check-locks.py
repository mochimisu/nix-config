"""Compare standalone component pins with the root inputs they follow."""

import argparse
import json
from pathlib import Path
import subprocess


def lock_nodes(path):
    data = json.loads((path / "flake.lock").read_text())
    return data["nodes"], data["nodes"][data["root"]]["inputs"]


def local_inputs(nodes, inputs):
    for name, key in inputs.items():
        if not isinstance(key, str):
            continue
        node = nodes[key]
        if node["locked"]["type"] == "path":
            path = Path(node["locked"]["path"])
            if path.parent not in (Path("pkgs"), Path("projects")) or node.get("parent") != []:
                raise ValueError(f"{name} must use a repository-relative component path")
            yield path, node["inputs"]


def check_pin(path, name, expected, sync):
    nodes, inputs = lock_nodes(path)
    actual = nodes[inputs[name]]
    if actual["locked"] == expected:
        return True
    if not sync:
        print(f"{path}: standalone {name} differs from the root pin")
        return False
    if (
        expected["type"] != "github"
        or actual["original"].get("rev", expected["rev"]) != expected["rev"]
    ):
        raise ValueError(f"Review {path}/flake.nix before updating {name}")
    url = "github:{owner}/{repo}/{rev}".format(**expected)
    subprocess.run(
        ["nix", "flake", "lock", f"./{path}", "--override-input", name, url],
        check=True,
    )
    return check_pin(path, name, expected, False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--sync", action="store_true", help="Update drifted child locks to the root revisions"
    )
    args = parser.parse_args()
    nodes, inputs = lock_nodes(Path.cwd())
    components = dict(local_inputs(nodes, inputs))
    present = {p.parent for root in ("projects", "pkgs") for p in Path(root).glob("*/flake.nix")}
    if components.keys() != present:
        raise ValueError(f"Component/flake input mismatch: {present ^ components.keys()}")
    ok = True
    for path, follows in sorted(components.items()):
        if follows.get("nixpkgs") != ["nixpkgs"]:
            raise ValueError(f"{path} must follow root nixpkgs")
        for name, source in follows.items():
            if isinstance(source, list) and len(source) == 1:
                expected = nodes[inputs[source[0]]]["locked"]
                if not check_pin(path, name, expected, args.sync):
                    ok = False
    print(f"Checked {len(components)} component locks.")
    return not ok


if __name__ == "__main__":
    raise SystemExit(main())
