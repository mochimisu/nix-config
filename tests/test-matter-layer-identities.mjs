import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

test("only requested Matter IDs are published, atomically and without logging values", t => {
  const dir = mkdtempSync(join(tmpdir(), "matter-layer-ids-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const helper = fileURLToPath(new URL("../machines/gaia/matter-layer-identities.mjs", import.meta.url));
  const source = join(dir, "test.env");
  const output = join(dir, "out.env");
  function prepare(...keys) {
    const result = spawnSync(process.execPath, [helper, source, output, ...keys], { encoding: "utf8" });
    assert.doesNotMatch(result.stdout + result.stderr, /sample|private/);
    return result.status;
  }
  writeFileSync(source, 'MATTER_UID_A="sample1+/="\nMATTER_UID_B=sample2\nOTHER=private\n');
  assert.equal(prepare("MATTER_UID_A", "MATTER_UID_A"), 0);
  assert.equal(readFileSync(output, "utf8"), "MATTER_UID_A=sample1+/=\n");
  assert.equal(statSync(output).mode & 0o777, 0o640);
  assert.notEqual(prepare("OTHER"), 0);
  assert.notEqual(prepare("MATTER_UID_MISSING"), 0);
  writeFileSync(source, 'MATTER_UID_A="sample1\nOTHER=private"\n');
  assert.notEqual(prepare("MATTER_UID_A"), 0);
  assert.equal(readFileSync(output, "utf8"), "MATTER_UID_A=sample1+/=\n");
});
