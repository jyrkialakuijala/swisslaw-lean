// Run the web calculators (docs/calc.js) on the cases Lean computed
// (docs/data/vectors.json) and report every disagreement.
//   node tools/check_vectors.mjs
import { readFileSync } from "node:fs";
import * as calc from "../docs/calc.js";

const v = JSON.parse(readFileSync(new URL("../docs/data/vectors.json", import.meta.url)));
let failures = 0, total = 0;

// Canonical JSON: BigInt as number, object keys sorted (Lean sorts them).
const canon = (x) => JSON.stringify(x, (_, v) => {
  // Above 2^53 two different amounts can become the same double and agree falsely.
  if (typeof v === "bigint" || typeof v === "number") {
    if (!Number.isSafeInteger(Number(v)) && Number.isInteger(Number(v))) throw new Error(`integer beyond 2^53: ${v}`);
    return Number(v);
  }
  if (v && typeof v === "object" && !Array.isArray(v))
    return Object.fromEntries(Object.keys(v).sort().map((k) => [k, v[k]]));
  return v;
});

function expect(section, i, got, want) {
  total++;
  const g = canon(got);
  const w = canon(want);
  if (g !== w) {
    failures++;
    if (failures <= 20) console.error(`${section}[${i}]: calc.js ${g}, Lean ${w}`);
  }
}

v.majorities.forEach((c, i) => expect("majorities", i, calc.majorities(c.yes, c.no),
  { people: c.people, cantons: c.cantons, standesYesHalves: c.standesYesHalves }));

v.segments.forEach((c, i) => expect("segments", i,
  [calc.statutorySegment(c.client), calc.segment(c.client, c.declaration)], [c.statutory, c.segment]));

v.duties.forEach((c, i) => {
  const { segment, service, kidRequired, waived, ...want } = c;
  expect("duties", i, calc.duties(segment, service, kidRequired, waived), want);
});

v.capital.forEach((c, i) => expect("capital", i,
  calc.capitalStatus(c.category, c, c, c.ccyb), c.status));
v.capitalEdges.forEach((c, i) => expect("capitalEdges", i,
  calc.capitalStatus(c.category, c, c, c.ccyb), c.status));

v.liquidity.forEach((c, i) => expect("liquidity", i,
  [calc.eligibleHqla(c), calc.netOutflow(c), calc.meetsLcr(c, c)],
  [c.eligibleHqla, c.netOutflow, c.meetsLcr]));

console.log(`check_vectors: ${total - failures} of ${total} cases agree with Lean`);
process.exit(failures ? 1 : 0);
