// Only the selected Matter identity variables may cross into the rules process.
import { chmodSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { parseEnv } from "node:util";

const [source, output, ...keys] = process.argv.slice(2);
const values = parseEnv(readFileSync(source, "utf8"));
const lines = new Set();
for (const key of keys) {
  if (!/^MATTER_UID_[A-Z0-9_]+$/.test(key)) throw new Error("Expected a Matter identity variable");
  const value = values[key]?.trim();
  if (!value || !/^[A-Za-z0-9_.:+/=-]+$/.test(value)) throw new Error("Missing or invalid Matter identity for " + key);
  lines.add(key + "=" + value);
}

// A failed preparation must never leave a partial file for live development.
const temp = mkdtempSync(join(dirname(output), ".matter-identities-"));
try {
  const next = join(temp, "ids.env");
  writeFileSync(next, [...lines].join("\n") + "\n", { mode: 0o600 });
  chmodSync(next, 0o640);
  renameSync(next, output);
} finally {
  rmSync(temp, { recursive: true, force: true });
}
