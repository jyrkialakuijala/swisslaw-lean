// Calculators for the web pages, transcribed from the Lean definitions.
// Every function here is checked against cases computed by Lean itself
// (docs/data/vectors.json, written by `lake exe vectors`) by
// tools/check_vectors.mjs. Arithmetic is on BigInt, so that division rounds
// down and nothing overflows, as with Lean's Nat.

const N = (x) => BigInt(x);
const min = (a, b) => (a < b ? a : b);
const sub = (a, b) => (a > b ? a - b : 0n); // truncated subtraction, as on Nat

// ---------------------------------------------------------------- Art. 142 BV

export const CANTONS = ["ZH", "BE", "LU", "UR", "SZ", "OW", "NW", "GL", "ZG", "FR", "SO", "BS", "BL",
  "SH", "AR", "AI", "SG", "GR", "AG", "TG", "TI", "VD", "VS", "NE", "GE", "JU"];
// Art. 142 Abs. 4 BV: these six have half a cantonal vote.
export const HALF_VOTE = new Set(["OW", "NW", "BS", "BL", "AR", "AI"]);

/** yes, no: arrays of 26 counts in the order of CANTONS. */
export function majorities(yes, no) {
  let y = 0n, n = 0n, halves = 0;
  CANTONS.forEach((c, i) => {
    const cy = N(yes[i]), cn = N(no[i]);
    y += cy; n += cn;
    if (cn < cy) halves += HALF_VOTE.has(c) ? 1 : 2;
  });
  return { people: n < y, cantons: 46 < 2 * halves, standesYesHalves: halves };
}

// ------------------------------------------------------- FIDLEG Art. 4 and 5

function isLarge(f) {
  const a = N(f.balanceSheetTotal) > 20000000n;
  const b = N(f.revenue) > 40000000n;
  const c = N(f.equity) > 2000000n;
  return (a && b) || (a && c) || (b && c);
}

/** The letter of Art. 4 Abs. 3 FIDLEG, or null. */
export function professionalLetter(k) {
  switch (k.kind) {
    case "financialIntermediary": return "a";
    case "insurer": return "b";
    case "foreignSupervised": return "c";
    case "centralBank": return "d";
    case "publicBody": return k.professionalTreasury ? "e" : null;
    case "pensionFund": return k.professionalTreasury ? "f" : null;
    case "company": return k.professionalTreasury ? "g" : (isLarge(k) ? "h" : null);
    case "privateInvestmentStructure": return k.professionalTreasury ? "i" : null;
    default: return null;
  }
}

export function statutorySegment(k) {
  if (k.kind === "publicBody" && k.nationalOrSupranational && k.professionalTreasury) return "institutional";
  const l = professionalLetter(k);
  if (l === null) return "retail";
  return "abcd".includes(l) ? "institutional" : "professional";
}

export function isWealthy(knowledge, assets) {
  const a = N(assets);
  return (knowledge && a >= 500000n) || a >= 2000000n;
}

/** Art. 5: the segment a declaration leads to, or null if it is not open. */
export function declarationResult(k, d) {
  const stat = statutorySegment(k);
  switch (d.declaration) {
    case "optOut":
      if ((k.kind === "naturalPerson" || k.kind === "privateInvestmentStructure") && stat === "retail")
        return isWealthy(d.knowledge, d.assets) ? "professional" : null;
      return null;
    case "toInstitutional": {
      const l = professionalLetter(k);
      return l === "f" || l === "g" || k.kind === "collectiveInvestmentScheme" ? "institutional" : null;
    }
    case "optIn": return stat === "professional" ? "retail" : null;
    case "onlyProfessional": return stat === "institutional" ? "professional" : null;
  }
  return null;
}

export function segment(k, d) {
  return (d && declarationResult(k, d)) || statutorySegment(k);
}

// ---------------------------------------------------- FIDLEG Art. 8–16, 20

const EXECUTION_ONLY = new Set(["purchaseOrSale", "receptionAndTransmission"]);
const ADVICE = new Set(["transactionAdvice", "portfolioAdvice"]);

export function serviceTest(s) {
  if (s === "transactionAdvice") return "appropriateness";
  if (s === "portfolioAdvice" || s === "portfolioManagement") return "suitability";
  return "none";
}

/** [knowledge and experience, financial circumstances, investment objectives] */
export function inquiry(seg, t) {
  const presumed = seg !== "retail";
  if (t === "none") return [false, false, false];
  if (t === "appropriateness") return [!presumed, false, false];
  return [!presumed, !presumed, true];
}

export function duties(seg, s, kid, waived = false) {
  if (seg === "institutional")
    return { test: "none", inquiry: [false, false, false], inform: false, informNoTest: false,
      keyInformationDocument: false, document: false, documentAdviceReasons: false, account: false };
  const info = !(seg === "professional" && waived);
  const t = serviceTest(s);
  return { test: t, inquiry: inquiry(seg, t), inform: info, informNoTest: EXECUTION_ONLY.has(s),
    keyInformationDocument: info && seg === "retail" && ADVICE.has(s) && kid,
    document: info, documentAdviceReasons: info && ADVICE.has(s), account: info };
}

// ------------------------------------------------- ERV Art. 42–44, Anhang 8

const MIN = { cet1: 450n, at1: 150n, t2: 200n };
const BUFFER = { 1: [370n, 50n, 60n], 2: [370n, 50n, 60n], 3: [330n, 30n, 40n], 4: [290n, 10n, 20n], 5: [250n, 0n, 0n] };

/** Thresholds in basis points of RWA, cumulative by quality. */
export function thresholds(cat, ccyb = 0) {
  const [b1, b2, b3] = BUFFER[cat], k = N(ccyb);
  return { cet1: MIN.cet1 + b1 + k, tier1: MIN.cet1 + MIN.at1 + b1 + b2 + k,
    total: MIN.cet1 + MIN.at1 + MIN.t2 + b1 + b2 + b3 + k };
}

const atLeast = (part, whole, r) => r * whole <= 10000n * part;

export function capitalStatus(cat, c, e, ccyb = 0) {
  const cet1 = N(c.cet1), tier1 = cet1 + N(c.at1), total = tier1 + N(c.t2);
  const rwa = N(e.rwa), lev = N(e.leverageExposure);
  const leverage = atLeast(tier1, lev, 300n);
  const minimum = leverage && atLeast(total, rwa, 800n) && atLeast(cet1, rwa, 450n) && atLeast(tier1, rwa, 600n);
  if (!minimum) return "belowMinimum";
  const t = thresholds(cat, ccyb);
  const target = leverage && atLeast(cet1, rwa, t.cet1) && atLeast(tier1, rwa, t.tier1) && atLeast(total, rwa, t.total);
  return target ? "compliant" : "bufferShortfall";
}

// ---------------------------------------------------------- LiqV Art. 13–16

export function eligibleLevel2(h) {
  const l1 = N(h.level1);
  const l2a = (N(h.level2a) * 85n) / 100n;
  const l2b = (N(h.level2b) * 50n) / 100n;
  const cap40 = (2n * l1) / 3n;
  const a = min(l2a, cap40);
  const b = min(l2b, min((15n * l1 + 15n * a) / 85n, sub(cap40, a)));
  return [a, b];
}

export function eligibleHqla(h) {
  const [a, b] = eligibleLevel2(h);
  return N(h.level1) + a + b;
}

export function netOutflow(f) {
  const o = N(f.outflows);
  return sub(o, min(N(f.inflows), (75n * o) / 100n));
}

export function meetsLcr(h, f) {
  return netOutflow(f) <= eligibleHqla(h);
}
