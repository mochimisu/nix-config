import json
from pathlib import Path
from tempfile import NamedTemporaryFile


def swap(a, b):
    return [
        {"from": {"key_code": source}, "to": [{"key_code": target}]}
        for source, target in ((a, b), (b, a))
    ]


def device_rule(description, device, swaps):
    for rule in swaps:
        rule["type"] = "basic"
        rule["from"]["modifiers"] = {"optional": ["any"]}
        rule["conditions"] = [{"type": "device_if", "identifiers": [device]}]
    return {"description": description, "manipulators": swaps}


path = Path.home() / ".config/karabiner/karabiner.json"

if path.exists():
    config = json.loads(path.read_text())
else:
    config = {"profiles": [{"name": "Default profile", "selected": True}]}

profiles = config["profiles"]
profile = next((p for p in profiles if p.get("selected")), profiles[0])
simple = swap("escape", "grave_accent_and_tilde") + swap("caps_lock", "left_control")
sources = {r["from"]["key_code"] for r in simple}
# Remove the old global swap when migrating to the built-in-only rule.
old_swap = swap("backslash", "delete_or_backspace")
simple = [
    r
    for r in profile.get("simple_modifications", [])
    if r["from"].get("key_code") not in sources and r not in old_swap
] + simple

managed = [
    device_rule(
        "Built-in keyboard: swap Backslash and Delete",
        {"is_built_in_keyboard": True},
        swap("backslash", "delete_or_backspace"),
    ),
    device_rule(
        "QK ALICE: swap Command and Option",
        {"vendor_id": 0x4F57, "product_id": 0x4110},
        swap("left_command", "left_option") + swap("right_command", "right_option"),
    ),
]
descriptions = {r["description"] for r in managed}
complex_mods = profile.setdefault("complex_modifications", {})
rules = [
    r for r in complex_mods.get("rules", []) if r.get("description") not in descriptions
] + managed
if simple != profile.get("simple_modifications") or rules != complex_mods.get("rules"):
    profile["simple_modifications"] = simple
    complex_mods["rules"] = rules
    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile("w", dir=path.parent, delete=False) as tmp:
        json.dump(config, tmp, indent=4)
        tmp.write("\n")
    Path(tmp.name).replace(path)
