// Turn one run directory (cases.tsv, versions.txt and one pq-site-check JSON per case) into RESULTS.md and
// results.json, and exit 1 if any case that ran did not give the expected answer.
//
//   node runs/summarize.mjs runs/YYYY-MM-DD
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const dir = process.argv[2];
if (!dir) {
  console.error("usage: summarize.mjs <run dir>");
  process.exit(2);
}

const cases = readFileSync(join(dir, "cases.tsv"), "utf8")
  .split("\n")
  .filter(Boolean)
  .map((l) => {
    const [name, expect, status] = l.split("\t");
    return { name, expect, status };
  });

/** Read one pq-site-check report and decide whether it matches the expectation. */
export function judge(report, expect) {
  const t = report.tls?.[0];
  if (!t || !t.reachable) return { ok: false, why: "not reachable" };
  const hybrid = (t.groups ?? []).find((g) => g.name === "X25519MLKEM768");
  const accepted = Boolean(hybrid?.accepted);
  const negotiated = t.negotiatedGroup ?? "";
  const res = { version: t.version, negotiated, x25519mlkem768: accepted, acceptedGroups: (t.groups ?? []).filter((g) => g.accepted).map((g) => g.name) };
  if (expect === "hybrid") return { ...res, ok: accepted && negotiated === "X25519MLKEM768", why: accepted ? "" : "hybrid not accepted" };
  return { ...res, ok: !accepted && t.negotiatedQuantum !== "hybrid", why: accepted ? "hybrid accepted, expected none" : "" };
}

const rows = [];
let failed = 0;
for (const c of cases) {
  const file = join(dir, `${c.name}.json`);
  if (c.status !== "ran" || !existsSync(file)) {
    rows.push({ ...c, ok: null });
    continue;
  }
  const r = judge(JSON.parse(readFileSync(file, "utf8")), c.expect);
  if (!r.ok) failed++;
  rows.push({ ...c, ...r });
}

const versions = existsSync(join(dir, "versions.txt")) ? readFileSync(join(dir, "versions.txt"), "utf8").trim() : "";
const md = [
  "# Local run",
  "",
  "Each server ran on 127.0.0.1 with a throwaway self-signed certificate and was checked with pq-site-check, which",
  "offers each key-exchange group on its own and records which ones the server accepts. `expected` is what the",
  "recipe should give: `hybrid` (X25519MLKEM768 accepted and negotiated) or `classical` (no hybrid accepted, the",
  "negative control). The raw pq-site-check JSON for each case is next to this file.",
  "",
  "| case | expected | negotiated group | X25519MLKEM768 accepted | groups accepted alone | result |",
  "|---|---|---|---|---|---|",
  ...rows.map((r) =>
    r.ok === null
      ? `| ${r.name} | ${r.expect} | | | | ${r.status} |`
      : `| ${r.name} | ${r.expect} | ${r.negotiated || "none"} | ${r.x25519mlkem768 ? "yes" : "no"} | ${r.acceptedGroups.join(", ")} | ${r.ok ? "pass" : `FAIL (${r.why})`} |`,
  ),
  "",
  "## Versions",
  "",
  "```text",
  versions,
  "```",
  "",
].join("\n");
writeFileSync(join(dir, "RESULTS.md"), md);
writeFileSync(join(dir, "results.json"), `${JSON.stringify({ cases: rows }, null, 2)}\n`);
console.log(md);
process.exit(failed ? 1 : 0);
