// Offline checks for this repository (no network, no servers):
//  - every recipe has a README with a dated "Sources (checked YYYY-MM-DD)" section and https links;
//  - every recipe either points at a recorded run or says "Documented, not run here";
//  - every recorded run's RESULTS.md matches its raw pq-site-check JSON files, and no case that ran failed.
//
//   node scripts/check.mjs
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { execFileSync } from "node:child_process";

const root = new URL("..", import.meta.url).pathname;
const errors = [];
const fail = (m) => errors.push(m);

for (const name of readdirSync(join(root, "recipes"))) {
  const dir = join(root, "recipes", name);
  if (!statSync(dir).isDirectory()) continue;
  const readme = join(dir, "README.md");
  if (!existsSync(readme)) {
    fail(`recipes/${name}: no README.md`);
    continue;
  }
  const text = readFileSync(readme, "utf8");
  if (!/Sources \(checked \d{4}-\d{2}-\d{2}\)/.test(text)) fail(`recipes/${name}/README.md: no "Sources (checked YYYY-MM-DD)" line`);
  if (!/https:\/\/\S+/.test(text)) fail(`recipes/${name}/README.md: no source links`);
  const ran = /runs\/\d{4}-\d{2}-\d{2}/.test(text);
  const documented = /Documented, not run here/.test(text);
  if (ran === documented) fail(`recipes/${name}/README.md: must either link a run in runs/ or say "Documented, not run here"`);
}

const runsDir = join(root, "runs");
const runs = readdirSync(runsDir).filter((d) => /^\d{4}-\d{2}-\d{2}$/.test(d));
if (!runs.length) fail("runs/: no recorded run");
for (const r of runs) {
  const dir = join(runsDir, r);
  const before = readFileSync(join(dir, "RESULTS.md"), "utf8");
  // Re-derive the table from the raw JSON: summarize.mjs exits 1 on any failed case.
  try {
    execFileSync(process.execPath, [join(runsDir, "summarize.mjs"), dir], { stdio: "pipe" });
  } catch (e) {
    fail(`runs/${r}: a case failed or the summary could not be rebuilt\n${e.stdout ?? ""}`);
  }
  const after = readFileSync(join(dir, "RESULTS.md"), "utf8");
  if (before !== after) fail(`runs/${r}/RESULTS.md does not match its JSON files (it was rebuilt; check git diff)`);
  const cases = readFileSync(join(dir, "cases.tsv"), "utf8").trim().split("\n");
  for (const line of cases) {
    const [name, , status] = line.split("\t");
    if (status === "ran" && !existsSync(join(dir, `${name}.json`))) fail(`runs/${r}: ${name} ran but has no JSON`);
  }
}

if (errors.length) {
  for (const e of errors) console.error(`FAIL ${e}`);
  process.exit(1);
}
console.log(`ok: ${readdirSync(join(root, "recipes")).length} recipes, ${runs.length} run(s)`);
