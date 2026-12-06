#!/usr/bin/env python3
"""Guarded ASAR member replacement; preserve unpacked entries and integrity data."""
import hashlib
import json
import os
import runpy
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile


# Exact chunk and inline helpers reviewed against ChatGPT 26.1201.41126.
# The entry point now loads webpack chunks; patch only this reviewed runtime chunk.
MAIN_MEMBER = ".vite/build/early-bootstrap-916-3539fd2a37f1bebe.js"
EXECUTOR_COPY = 'await tx().cp(r.cwd,e,{recursive:!0})'
EXECUTOR_HELPER = 'async function({executorPluginRoot:e,resourcesPath:t}){let r=await ot({useWsl:!1,resourcesPath:t});return null==r?null:(await tx().cp(r.cwd,e,{recursive:!0}),"win32"!==process.platform&&(r.command=tc().join(e,tc().relative(r.cwd,r.command))),r.cwd="win32"===process.platform?await tx().realpath(e):e,r.enabled=!0,delete r.env?.CODEX_MCP_PARENT_BINDING_ID,r.env={...r.env,CODEX_APP_TOOLS_CALLER_HOST_ID:tp.iwv},await tx().writeFile(tc().join(e,".mcp.json"),`${JSON.stringify({mcpServers:{codex_app:r}},null,2)}\n`,"utf8"),r.cwd)}'
EXECUTOR_REPLACEMENT = (
    "await codexNixCopyExecutorPlugin({fs:tx(),path:tc(),"
    "sourceRoot:r.cwd,pluginRoot:e})"
)
CUSTOMIZATION_START = "async function(e){let t,r=e.pluginName===iD.t_&&iO();"
CUSTOMIZATION_END = "({liveVisualizationSkillVariant:e.liveVisualizationSkillVariant,pluginName:t.name,pluginRoot:i})"
# Covers the full reviewed function: audio skill + manifest writes, and removal
# of visualize/skills/live. The existing helper makes owned directories writable
# for removal but only the same two non-executable manifest/skill files writable.
CUSTOMIZATION_SHA256 = "96937da1785c14cf43647d76581e3b5fcc5e193cbdcbbd3a9c8a1608a799910a"


def entries(node, prefix=""):
    for name, entry in node.get("files", {}).items():
        member = f"{prefix}/{name}" if prefix else name
        if "files" in entry:
            yield from entries(entry, member)
        else:
            yield member, entry


def header(stream):
    first = stream.read(16)
    if len(first) != 16:
        raise ValueError("Truncated ASAR header")
    outer, size, payload, length = struct.unpack("<4I", first)
    if outer != 4 or size != payload + 4 or payload != 4 + ((length + 3) & ~3):
        raise ValueError("Unsupported ASAR header layout")
    encoded = stream.read(length)
    if len(encoded) != length or len(stream.read((-length) % 4)) != (-length) % 4:
        raise ValueError("Truncated ASAR header")
    index = json.loads(encoded)
    if not isinstance(index, dict) or not isinstance(index.get("files"), dict):
        raise ValueError("Unsupported ASAR file index")
    return index, 8 + size


def integrity(data, block_size):
    if type(block_size) is not int or block_size <= 0:
        raise ValueError("Unsupported ASAR integrity block size")
    return {
        "algorithm": "SHA256",
        "hash": hashlib.sha256(data).hexdigest(),
        "blockSize": block_size,
        "blocks": [hashlib.sha256(data[i:i + block_size]).hexdigest()
                   for i in range(0, max(1, len(data)), block_size)],
    }


def main(archive, helper, window_patch, window_test):
    export = "\nmodule.exports = codexNixPrepareBundledCopy;\n"
    helper_text = helper.read_text()
    if not helper_text.endswith(export):
        raise ValueError("Unexpected permission helper export")
    helper_text = helper_text[:-len(export)]
    if any(helper_text.count("async function " + name + "(") != 1 for name in (
            "codexNixPrepareBundledCopy", "codexNixCopyExecutorPlugin")):
        raise ValueError("Expected both permission helper definitions exactly once")
    copy_call = "}(n,i),await " + CUSTOMIZATION_START
    replacement = (
        "}(n,i),await codexNixPrepareBundledCopy({"
        "fs:tx(),path:tl,pluginRoot:i,pluginName:t.name,"
        'computerUseAudioEnabled:t.name==="computer-use"&&iO()}),await '
        + CUSTOMIZATION_START
    )
    with archive.open("rb") as src:
        index, body_start = header(src)
        candidates = [(p, e) for p, e in entries(index)
                      if p == MAIN_MEMBER]
        if len(candidates) != 1:
            raise ValueError("Expected the reviewed bundled runtime chunk: " + MAIN_MEMBER + "")
        member, entry = candidates[0]
        if entry.get("unpacked") or "link" in entry:
            raise ValueError("Main module must be packed and regular")
        offset, size = int(entry["offset"]), entry["size"]
        # Check bounds and all packed intervals before producing a new archive.
        # Unpacked/link entries are opaque metadata and are never rewritten.
        body_size = archive.stat().st_size - body_start
        intervals = []
        for path, item in entries(index):
            if item.get("unpacked") or "link" in item:
                continue
            start, length = int(item["offset"]), item["size"]
            if (type(length) is not int or start < 0 or length < 0 or
                    start + length > body_size):
                raise ValueError("Invalid or truncated ASAR member: " + path)
            if length:
                intervals.append((start, start + length, path))
        intervals.sort()
        for previous, current in zip(intervals, intervals[1:]):
            # ASAR can deduplicate unchanged files into an identical interval.
            # An alias of main cannot be preserved when only main is patched.
            identical_unrelated = (previous[:2] == current[:2] and
                                   previous[2] != member and current[2] != member)
            if previous[1] > current[0] and not identical_unrelated:
                raise ValueError("Overlapping ASAR members")
        src.seek(body_start + offset)
        original = src.read(size)
        old_integrity = entry["integrity"]
        block_size = old_integrity["blockSize"]
        if old_integrity != integrity(original, block_size):
            raise ValueError("Original member failed its ASAR integrity check")
        text = original.decode("utf-8")
        if any(name in text for name in (
                "codexNixPrepareBundledCopy", "codexNixCopyExecutorPlugin")):
            raise ValueError("Archive already patched")
        if text.count(copy_call) != 1 or text.count(CUSTOMIZATION_END) != 1:
            raise ValueError("Upstream copy/customization code changed; review patch")
        if (text.count(EXECUTOR_HELPER) != 1 or
                text.count("async function({executorPluginRoot:e,resourcesPath:t})") != 1):
            raise ValueError("Upstream executor copy helper changed; review patch")
        # Fail closed on any change to the complete customization function.
        customization = text.split(CUSTOMIZATION_START, 1)[1].split(CUSTOMIZATION_END, 1)[0]
        customization = CUSTOMIZATION_START + customization
        if hashlib.sha256(customization.encode()).hexdigest() != CUSTOMIZATION_SHA256:
            raise ValueError("Upstream customization targets changed; review patch")
        patched = helper_text + "\n" + text.replace(copy_call, replacement).replace(
            EXECUTOR_HELPER,
            EXECUTOR_HELPER.replace(EXECUTOR_COPY, EXECUTOR_REPLACEMENT),
        )
        patched = runpy.run_path(str(window_patch))["patch"](patched).encode("utf-8")
        subprocess.run(["node", str(window_test)], input=patched, check=True)
        subprocess.run(["node", "--check"], input=patched, check=True)
        delta = len(patched) - size
        for path, item in entries(index):
            if path == member:
                item["size"] = len(patched)
                item["integrity"] = integrity(patched, block_size)
            elif not item.get("unpacked") and "link" not in item and "offset" in item:
                start = int(item["offset"])
                if start >= offset + size:
                    item["offset"] = str(start + delta)
        encoded = json.dumps(index, ensure_ascii=False, separators=(",", ":")).encode()
        padding = (-len(encoded)) % 4
        payload = 4 + len(encoded) + padding
        fd, temporary = tempfile.mkstemp(prefix=".app.asar.", dir=archive.parent)
        try:
            with os.fdopen(fd, "wb") as dst:
                dst.write(struct.pack("<4I", 4, payload + 4, payload, len(encoded)))
                dst.write(encoded)
                dst.write(b"\0" * padding)
                src.seek(body_start)
                remaining = offset
                while remaining:
                    chunk = src.read(min(1024 * 1024, remaining))
                    if not chunk:
                        raise ValueError("Truncated ASAR body")
                    dst.write(chunk)
                    remaining -= len(chunk)
                dst.write(patched)
                src.seek(body_start + offset + size)
                shutil.copyfileobj(src, dst)
            os.chmod(temporary, archive.stat().st_mode & 0o7777)
            os.replace(temporary, archive)
        finally:
            if os.path.exists(temporary):
                os.unlink(temporary)
    print(f"Patched {member}; preserved all other members and unpacked metadata")


if __name__ == "__main__":
    if len(sys.argv) != 5:
        raise SystemExit("usage: patch-bundled-copy.py APP.ASAR HELPER.CJS WINDOW_PATCH.PY WINDOW_TEST.CJS")
    main(*(Path(arg) for arg in sys.argv[1:]))
