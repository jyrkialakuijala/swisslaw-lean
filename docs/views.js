// Visualizations of the data in docs/data: citation graph, coverage treemap,
// findings, version diffs, amendment timeline, double majority and the
// revision routes of the Constitution. Plain SVG, no dependencies.
//
// The data functions at the top are pure and exported, so that they can be run
// under node against the JSON files; the page code at the bottom only runs in a
// browser. Nothing here is random: the graph layout starts from a circle.

import { CANTONS, HALF_VOTE, majorities } from "./calc.js";

// ============================================================ data functions

/** Acts as graph nodes and the citations between them as directed edges. */
export function graphData(structure, links) {
  const acts = structure.acts.map((a) => a.abbrev);
  const idx = new Map(acts.map((a, i) => [a, i]));
  const nodes = structure.acts.map((a) => ({ id: a.abbrev, title: a.title, articles: a.articles.length }));
  const edges = [];
  for (const [k, count] of Object.entries(links.edges)) {
    const [from, to] = k.split("→");
    if (idx.has(from) && idx.has(to) && from !== to)
      edges.push({ from: idx.get(from), to: idx.get(to), count, faults: [] });
  }
  for (const f of links.crossFaults) {
    const from = f.site.split(":")[0];
    const e = edges.find((x) => acts[x.from] === from && acts[x.to] === f.act);
    if (e) e.faults.push(f);
  }
  return { nodes, edges };
}

/** Fruchterman–Reingold layout from a deterministic circle; edge weight log(1+count). */
export function forceLayout(n, edges, { width = 900, height = 600, iters = 500 } = {}) {
  const cx = width / 2, cy = height / 2;
  const pos = Array.from({ length: n }, (_, i) => {
    const a = (2 * Math.PI * i) / n - Math.PI / 2;
    return { x: cx + Math.cos(a) * width * 0.35, y: cy + Math.sin(a) * height * 0.35 };
  });
  const pair = new Map();
  for (const e of edges) {
    const key = Math.min(e.from, e.to) * n + Math.max(e.from, e.to);
    pair.set(key, (pair.get(key) || 0) + e.count);
  }
  const springs = [...pair].map(([k, c]) => [Math.floor(k / n), k % n, Math.log1p(c)]);
  const k = Math.sqrt((width * height) / n) * 0.55;
  let t = width / 8;
  for (let it = 0; it < iters; it++) {
    const d = pos.map(() => ({ x: 0, y: 0 }));
    for (let i = 0; i < n; i++)
      for (let j = i + 1; j < n; j++) {
        const dx = pos[i].x - pos[j].x, dy = pos[i].y - pos[j].y;
        const dist = Math.max(Math.hypot(dx, dy), 0.01), f = (k * k) / dist;
        d[i].x += (dx / dist) * f; d[i].y += (dy / dist) * f;
        d[j].x -= (dx / dist) * f; d[j].y -= (dy / dist) * f;
      }
    for (const [i, j, w] of springs) {
      const dx = pos[i].x - pos[j].x, dy = pos[i].y - pos[j].y;
      const dist = Math.max(Math.hypot(dx, dy), 0.01), f = ((dist * dist) / k) * (0.04 + w / 25);
      d[i].x -= (dx / dist) * f; d[i].y -= (dy / dist) * f;
      d[j].x += (dx / dist) * f; d[j].y += (dy / dist) * f;
    }
    for (let i = 0; i < n; i++) {
      d[i].x += (cx - pos[i].x) * 0.4; d[i].y += (cy - pos[i].y) * 0.4;
      const len = Math.max(Math.hypot(d[i].x, d[i].y), 0.01), step = Math.min(len, t);
      pos[i].x += (d[i].x / len) * step; pos[i].y += (d[i].y / len) * step;
    }
    t = Math.max(t * 0.985, 0.5);
  }
  return pos;
}

/** Squarified treemap (Bruls, Huizing, van Wijk): sets x, y, w, h on each item with value > 0. */
export function squarify(items, x, y, w, h) {
  const total = items.reduce((s, i) => s + i.value, 0);
  if (!(total > 0) || w <= 0 || h <= 0) return items;
  const scale = (w * h) / total;
  const rest = items.filter((i) => i.value > 0).map((i) => ({ item: i, a: i.value * scale })).sort((p, q) => q.a - p.a);
  let r = { x, y, w, h }, row = [];
  const worst = (row, side) => {
    let s = 0, mx = 0, mn = Infinity;
    for (const c of row) { s += c.a; mx = Math.max(mx, c.a); mn = Math.min(mn, c.a); }
    return Math.max((side * side * mx) / (s * s), (s * s) / (side * side * mn));
  };
  const place = (row, r) => {
    const s = row.reduce((t, c) => t + c.a, 0);
    if (r.w >= r.h) {
      const sw = s / r.h; let yy = r.y;
      for (const c of row) { const hh = c.a / sw; Object.assign(c.item, { x: r.x, y: yy, w: sw, h: hh }); yy += hh; }
      return { x: r.x + sw, y: r.y, w: r.w - sw, h: r.h };
    }
    const sh = s / r.w; let xx = r.x;
    for (const c of row) { const ww = c.a / sh; Object.assign(c.item, { x: xx, y: r.y, w: ww, h: sh }); xx += ww; }
    return { x: r.x, y: r.y + sh, w: r.w, h: r.h - sh };
  };
  while (rest.length) {
    const side = Math.min(r.w, r.h);
    if (!row.length || worst([...row, rest[0]], side) <= worst(row, side)) row.push(rest.shift());
    else { r = place(row, r); row = []; }
  }
  if (row.length) place(row, r);
  return items;
}

/** Per act: articles and subdivisions in force, norms and how many a model reads. */
export function coverage(structure, norms) {
  return structure.acts.map((a) => {
    const n = norms.acts[a.abbrev] || { norms: [], subdivisions: 0 };
    const byArt = new Map();
    for (const x of n.norms) {
      const c = byArt.get(x.art) || { norms: 0, modelled: 0 };
      c.norms++; if (x.models.length) c.modelled++;
      byArt.set(x.art, c);
    }
    const articles = new Map();
    for (const r of a.articles) {
      if (r.status !== "inForce") continue;
      const value = r.subs.length || 1, c = byArt.get(r.id) || { norms: 0, modelled: 0 };
      articles.set(r.id, { id: r.id, heading: r.heading, value, norms: c.norms, modelled: c.modelled,
        share: Math.min(1, c.modelled / value) });
    }
    const normsModelled = n.norms.filter((x) => x.models.length).length;
    return {
      abbrev: a.abbrev, title: a.title, articles, articlesInForce: articles.size,
      articlesModelled: [...articles.values()].filter((x) => x.modelled > 0).length,
      norms: n.norms.length, normsModelled, subdivisions: n.subdivisions,
      share: n.subdivisions ? normsModelled / n.subdivisions : 0,
    };
  });
}

/** The hierarchy of one act as a tree of groups with articles in force as leaves. */
export function actTree(hier, cov) {
  const seen = new Set();
  const walk = (node) => {
    if (node.kind === "article") {
      const a = cov.articles.get(node.id);
      if (!a || seen.has(node.id)) return null;
      seen.add(node.id);
      return { leaf: true, ...a };
    }
    const children = (node.children || []).map(walk).filter(Boolean);
    const value = children.reduce((s, c) => s + c.value, 0);
    const modelled = children.reduce((s, c) => s + c.modelled, 0);
    return value ? { label: node.label, children, value, modelled } : null;
  };
  const root = walk({ label: cov.abbrev, children: hier || [] }) || { label: cov.abbrev, children: [], value: 0, modelled: 0 };
  const loose = [...cov.articles.values()].filter((a) => !seen.has(a.id)).map((a) => ({ leaf: true, ...a }));
  if (loose.length) {
    const v = loose.reduce((s, c) => s + c.value, 0);
    root.children.push({ label: "Outside the outline", children: loose, value: v, modelled: loose.reduce((s, c) => s + c.modelled, 0) });
    root.value += v;
  }
  return root;
}

export const FAMILIES = ["logic", "wording", "outdated", "reference", "numbering"];
export const BASES = ["proved", "mechanical", "reading"];

/** counts[basis][act][family], and the denominator per act. */
export function findingCounts(findings, structure, norms) {
  const acts = structure.acts.map((a) => a.abbrev);
  const families = [...FAMILIES, ...new Set(findings.map((f) => f.family).filter((f) => !FAMILIES.includes(f)))];
  const counts = {};
  for (const b of new Set([...BASES, ...findings.map((f) => f.basis)])) {
    counts[b] = {};
    for (const a of acts) counts[b][a] = Object.fromEntries(families.map((f) => [f, 0]));
  }
  for (const f of findings) if (counts[f.basis][f.act]) counts[f.basis][f.act][f.family]++;
  const subdivisions = Object.fromEntries(acts.map((a) => [a, norms.acts[a]?.subdivisions || 0]));
  return { acts, families, counts, subdivisions };
}

/** Word-level diff: a list of [op, word] with op "=", "-" or "+". */
export function wordDiff(before, after) {
  const a = (before || "").match(/\S+/g) || [], b = (after || "").match(/\S+/g) || [];
  let p = 0;
  while (p < a.length && p < b.length && a[p] === b[p]) p++;
  let s = 0;
  while (s < a.length - p && s < b.length - p && a[a.length - 1 - s] === b[b.length - 1 - s]) s++;
  const A = a.slice(p, a.length - s), B = b.slice(p, b.length - s);
  const out = a.slice(0, p).map((w) => ["=", w]);
  const n = A.length, m = B.length;
  if (n * m > 4e6) {
    out.push(...A.map((w) => ["-", w]), ...B.map((w) => ["+", w]));
  } else {
    const L = new Uint32Array((n + 1) * (m + 1));
    for (let i = n - 1; i >= 0; i--)
      for (let j = m - 1; j >= 0; j--)
        L[i * (m + 1) + j] = A[i] === B[j] ? L[(i + 1) * (m + 1) + j + 1] + 1
          : Math.max(L[(i + 1) * (m + 1) + j], L[i * (m + 1) + j + 1]);
    let i = 0, j = 0;
    while (i < n && j < m) {
      if (A[i] === B[j]) { out.push(["=", A[i]]); i++; j++; }
      else if (L[(i + 1) * (m + 1) + j] >= L[i * (m + 1) + j + 1]) out.push(["-", A[i++]]);
      else out.push(["+", B[j++]]);
    }
    while (i < n) out.push(["-", A[i++]]);
    while (j < m) out.push(["+", B[j++]]);
  }
  out.push(...a.slice(a.length - s).map((w) => ["=", w]));
  return out;
}

/** Amendment events per act and year (per article; history.json records them per subdivision). */
export function timelineData(history, acts) {
  const rows = [], all = [];
  let undated = 0;
  for (const act of acts) {
    const years = new Map(), seen = new Set();
    for (const e of history[act] || []) {
      // One event per article and amending act, however many subdivisions it touched.
      const k = `${e.art}|${e.kind}|${e.as}|${e.inForce}|${e.adopted}`;
      if (seen.has(k)) continue;
      seen.add(k);
      const d = e.inForce || e.adopted;
      if (!d) { undated++; continue; }
      const y = +d.slice(0, 4);
      if (!years.has(y)) years.set(y, []);
      years.get(y).push(e);
      all.push(y);
    }
    rows.push({ act, years });
  }
  return { rows, minYear: Math.min(...all), maxYear: Math.max(...all), undated };
}

/** Art. 142 BV for the explainer: cantonal votes in halves, via calc.majorities. */
export function doubleMajority(yesCantons, yesVotes, noVotes) {
  const yes = CANTONS.map((c) => (yesCantons.has(c) ? 1n : 0n));
  const no = CANTONS.map((c) => (yesCantons.has(c) ? 0n : 1n));
  const m = majorities(yes, no);
  const people = BigInt(noVotes) < BigInt(yesVotes);
  return { people, cantons: m.cantons, yesHalves: m.standesYesHalves, noHalves: 46 - m.standesYesHalves,
    accepted: people && m.cantons, tie: m.standesYesHalves === 23 };
}

// ================================================================== the page

if (typeof document !== "undefined") main();

async function main() {
  const NS = "http://www.w3.org/2000/svg";
  const $ = (id) => document.getElementById(id);
  const el = (tag, attrs = {}, ...kids) => {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs)) {
      if (k === "class") e.className = v; else if (k.startsWith("on")) e[k] = v; else e.setAttribute(k, v);
    }
    e.append(...kids);
    return e;
  };
  const S = (tag, attrs = {}, ...kids) => {
    const e = document.createElementNS(NS, tag);
    for (const [k, v] of Object.entries(attrs)) {
      if (k.startsWith("on")) e[k] = v; else e.setAttribute(k, v);
    }
    e.append(...kids);
    return e;
  };
  const fmt = (x, d = 0) => x.toLocaleString("en-GB", { minimumFractionDigits: d, maximumFractionDigits: d }).replace(/,/g, " ");
  const pct = (x) => (100 * x).toFixed(x > 0 && x < 0.01 ? 1 : 0) + " %";
  const reduced = matchMedia("(prefers-reduced-motion: reduce)");

  // tooltip
  const tipEl = $("tip");
  const tip = (e, html) => {
    tipEl.innerHTML = html; tipEl.classList.remove("hidden");
    const r = e.clientX !== undefined && e.type.startsWith("mouse") ? { x: e.clientX, y: e.clientY }
      : (() => { const b = e.target.getBoundingClientRect(); return { x: b.right, y: b.top }; })();
    const w = tipEl.offsetWidth, h = tipEl.offsetHeight;
    tipEl.style.left = Math.min(r.x + 12, innerWidth - w - 8) + "px";
    tipEl.style.top = (r.y + 14 + h > innerHeight ? r.y - h - 10 : r.y + 14) + "px";
  };
  const untip = () => tipEl.classList.add("hidden");
  const hover = (node, html) => {
    node.addEventListener("mousemove", (e) => tip(e, typeof html === "function" ? html() : html));
    node.addEventListener("mouseleave", untip);
    node.addEventListener("focus", (e) => tip(e, typeof html === "function" ? html() : html));
    node.addEventListener("blur", untip);
  };
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

  // tabs
  const tabs = [...document.querySelectorAll("nav button")];
  const shown = new Set(), pending = {};
  const show = (hash) => {
    let [name, arg] = decodeURIComponent(hash).split("/");
    if (!tabs.some((b) => b.dataset.tab === name)) name = "graph";
    if (arg) pending[name] = arg;
    for (const b of tabs) b.setAttribute("aria-selected", b.dataset.tab === name);
    for (const s of document.querySelectorAll("main > section")) s.classList.toggle("hidden", s.id !== name);
    history.replaceState(null, "", "#" + name + (arg ? "/" + arg : ""));
    untip();
    if (!shown.has(name)) { shown.add(name); render[name]?.(); }
    else if (arg) goto[name]?.(arg);
  };
  // «#diffs/BankV:42b» and «#timeline/BankV:42b:1.a» (the path with «.» for «/»): open the view at
  // a provision; the findings explorer links here.
  const goto = {};
  const target = (arg) => { const [act, art, path] = arg.split(":"); return { act, art, path: path ? path.replaceAll(".", "/") : "" }; };
  for (const b of tabs) b.onclick = () => show(b.dataset.tab);
  addEventListener("hashchange", () => show(location.hash.slice(1)));
  for (const a of document.querySelectorAll('a[href^="#"]')) a.onclick = (e) => { e.preventDefault(); show(a.getAttribute("href").slice(1)); };

  const cache = {};
  const load = (name) => (cache[name] ??= fetch("data/" + name + ".json").then((r) => r.json()));

  const render = {
    // ------------------------------------------------------------ 1. graph
    async graph() {
      const [structure, links] = await Promise.all([load("structure"), load("links")]);
      const { nodes, edges } = graphData(structure, links);
      const W = 900, H = 620, M = 50;
      // Acts without citations to the others sit in a column on the left; the rest get the force layout.
      const linked = nodes.map((_, i) => edges.some((e) => e.from === i || e.to === i));
      const sub = nodes.map((_, i) => i).filter((i) => linked[i]), at = new Map(sub.map((i, j) => [i, j]));
      const lone = nodes.map((_, i) => i).filter((i) => !linked[i]);
      const LX = lone.length ? 110 : 0;
      const raw = forceLayout(sub.length, edges.map((e) => ({ ...e, from: at.get(e.from), to: at.get(e.to) })), { width: W - LX, height: H });
      const xs = raw.map((p) => p.x), ys = raw.map((p) => p.y);
      const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
      const sx = (W - LX - 2 * M) / (x1 - x0 || 1), sy = (H - 2 * M) / (y1 - y0 || 1);
      const pos = nodes.map((_, i) => linked[i]
        ? { x: LX + M + (raw[at.get(i)].x - x0) * sx, y: M + (raw[at.get(i)].y - y0) * sy }
        : { x: 55, y: M + 20 + lone.indexOf(i) * 90 });
      const rad = nodes.map((n) => 6 + Math.sqrt(n.articles) * 1.3);
      const marker = (id, cls) => S("marker", { id, viewBox: "0 0 10 10", refX: 9, refY: 5, markerWidth: 7, markerHeight: 7,
        markerUnits: "userSpaceOnUse", orient: "auto-start-reverse" }, S("path", { d: "M0,0 L10,5 L0,10 z", class: cls }));
      const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": "Citation graph between the acts" },
        S("defs", {}, marker("arr", "arrowhead"), marker("arr-f", "arrowhead-f")));
      svg.querySelector(".arrowhead").style.fill = "var(--mute)";
      svg.querySelector(".arrowhead-f").style.fill = "var(--red)";
      const eg = S("g"), lg = S("g"), ng = S("g");
      svg.append(eg, lg, ng);
      if (lone.length) svg.append(S("text", { x: 55, y: 18, "text-anchor": "middle", class: "mute", "font-size": 11 }, "No citations"),
        S("text", { x: 55, y: 32, "text-anchor": "middle", class: "mute", "font-size": 11 }, "to the others"));
      const byNode = nodes.map(() => []);
      for (const e of edges) {
        const a = pos[e.from], b = pos[e.to];
        const dx = b.x - a.x, dy = b.y - a.y, len = Math.hypot(dx, dy) || 1;
        const c = { x: (a.x + b.x) / 2 - (dy / len) * len * 0.12, y: (a.y + b.y) / 2 + (dx / len) * len * 0.12 };
        const toward = (p, q, r) => { const l = Math.hypot(q.x - p.x, q.y - p.y) || 1; return { x: p.x + ((q.x - p.x) / l) * r, y: p.y + ((q.y - p.y) / l) * r }; };
        const s = toward(a, c, rad[e.from] + 2), t = toward(b, c, rad[e.to] + 3);
        const fault = e.faults.length > 0;
        const path = S("path", { d: `M${s.x},${s.y} Q${c.x},${c.y} ${t.x},${t.y}`, class: "edge" + (fault ? " fault" : ""),
          "stroke-width": 0.8 + Math.log2(1 + e.count) * 0.6, "marker-end": `url(#${fault ? "arr-f" : "arr"})` });
        eg.append(path);
        const info = `<b>${nodes[e.from].id} → ${nodes[e.to].id}</b>: ${e.count} citations` +
          (fault ? `<br><span style="color:var(--red)">${e.faults.length} to a provision that is repealed or missing</span>` : "");
        hover(path, info);
        const mid = { x: 0.25 * s.x + 0.5 * c.x + 0.25 * t.x, y: 0.25 * s.y + 0.5 * c.y + 0.25 * t.y };
        let label = null;
        if (e.count >= 40 || fault) {
          label = S("text", { x: mid.x, y: mid.y + 4, "text-anchor": "middle", class: "elabel halo" + (fault ? "" : " mute"),
            "font-size": 11 }, fault ? `${e.count}, ${e.faults.length} faulty` : String(e.count));
          if (fault) label.style.fill = "var(--red)";
          lg.append(label);
        }
        byNode[e.from].push([path, label]); byNode[e.to].push([path, label]);
      }
      nodes.forEach((n, i) => {
        const out = edges.filter((e) => e.from === i).reduce((s, e) => s + e.count, 0);
        const inc = edges.filter((e) => e.to === i).reduce((s, e) => s + e.count, 0);
        const g = S("g", { class: "node", tabindex: 0, role: "button",
          "aria-label": `${n.id}: ${n.articles} articles, ${out} citations out, ${inc} in` },
          S("circle", { cx: pos[i].x, cy: pos[i].y, r: rad[i] }),
          S("text", { x: pos[i].x, y: pos[i].y + rad[i] + 13, "text-anchor": "middle", class: "halo", "font-weight": 600 }, n.id));
        const on = (v) => {
          svg.classList.toggle("dim", v);
          for (const [p, l] of byNode[i]) { p.classList.toggle("on", v); l?.classList.toggle("on", v); }
        };
        g.addEventListener("mouseenter", () => on(true)); g.addEventListener("mouseleave", () => on(false));
        g.addEventListener("focus", () => on(true)); g.addEventListener("blur", () => on(false));
        hover(g, `<b>${n.id}</b> — ${esc(n.title)}<br>${n.articles} articles<br>${out} citations into other acts here, ${inc} from them`);
        g.onclick = g.onkeydown = (e) => { if (e.type === "click" || e.key === "Enter") location.href = "index.html#" + n.id; };
        ng.append(g);
      });
      $("g-svg").replaceChildren(svg);
      const faults = edges.flatMap((e) => e.faults);
      $("g-faults").replaceChildren(el("h3", {}, `Faulty citations between acts (${faults.length})`),
        el("ul", {}, ...faults.map((f) => el("li", {}, `${f.site.replace(":", " Art. ")} cites ${f.act} Art. ${f.art}${f.path ? " / " + f.path : ""} («${f.text}»): `,
          el("span", { class: "badge fault" }, f.fault === "repealed" ? "repealed" : f.fault === "noSubdivision" ? "no such subdivision" : f.fault)))));
      const sorted = [...edges].sort((a, b) => b.count - a.count);
      $("g-table").replaceChildren(el("table", { class: "data" },
        el("tr", {}, el("th", {}, "From"), el("th", {}, "To"), el("th", {}, "Citations"), el("th", {}, "Faulty")),
        ...sorted.map((e) => el("tr", {}, el("td", {}, nodes[e.from].id), el("td", { style: "text-align:left" }, nodes[e.to].id),
          el("td", {}, String(e.count)), el("td", {}, e.faults.length ? String(e.faults.length) : "")))));
    },

    // --------------------------------------------------------- 2. coverage
    async coverage() {
      const [structure, norms, hierarchy] = await Promise.all([load("structure"), load("norms"), load("hierarchy")]);
      const cov = coverage(structure, norms);
      const BINS = ["none", "up to 10 %", "10–25 %", "25–50 %", "over 50 %"];
      const bin = (s) => (s <= 0 ? 0 : s <= 0.1 ? 1 : s <= 0.25 ? 2 : s <= 0.5 ? 3 : 4);
      $("c-legend").replaceChildren(el("b", {}, "Share modelled:"), ...BINS.map((l, i) => el("span", { style: `--c:var(--q${i})` }, l)));
      const sel = $("c-act");
      sel.replaceChildren(el("option", { value: "" }, "All acts"), ...cov.map((c) => el("option", { value: c.abbrev }, c.abbrev)));
      const W = 960, H = 560;
      const draw = () => {
        const act = sel.value;
        const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": act ? `Treemap of ${act}` : "Treemap of all acts" });
        const cell = (n, label, info, onclick) => {
          const b = bin(n.share), g = S("g", { tabindex: 0, role: "link", "aria-label": label });
          g.append(S("rect", { x: n.x, y: n.y, width: Math.max(n.w, 0), height: Math.max(n.h, 0), class: "cell", fill: `var(--q${b})` }));
          if (n.w > 26 && n.h > 14)
            g.append(S("text", { x: n.x + 3, y: n.y + 12, "font-size": n.w > 60 && n.h > 30 ? 12 : 10, fill: `var(--qi${b})`, style: `fill:var(--qi${b})`,
              "pointer-events": "none" }, label.length * 6 > n.w ? label.slice(0, Math.max(1, Math.floor(n.w / 6.5))) : label));
          hover(g, info);
          g.onclick = onclick; g.onkeydown = (e) => { if (e.key === "Enter") onclick(); };
          svg.append(g);
        };
        if (!act) {
          const items = cov.map((c) => ({ c, value: c.subdivisions, share: c.share }));
          squarify(items, 0, 0, W, H);
          for (const it of items) {
            if (!it.w) continue;
            cell(it, it.c.abbrev, `<b>${it.c.abbrev}</b> — ${esc(it.c.title)}<br>${it.c.normsModelled} of ${it.c.subdivisions} subdivisions in force modelled (${pct(it.c.share)})`,
              () => { sel.value = it.c.abbrev; draw(); });
            if (it.w > 60 && it.h > 34) svg.append(S("text", { x: it.x + 3, y: it.y + 27, "font-size": 11, style: `fill:var(--qi${bin(it.share)})`, "pointer-events": "none" }, pct(it.share)));
          }
        } else {
          const c = cov.find((x) => x.abbrev === act);
          const root = actTree(hierarchy[act], c);
          const lay = (node, x, y, w, h, depth) => {
            const kids = node.children;
            const head = depth >= 1 && depth <= 2 && h > 40 && w > 60 ? 15 : depth < 5 && h > 12 && w > 12 ? 2 : 0;
            const pad = head ? 2 : 0;
            squarify(kids, x + pad, y + head, w - 2 * pad, h - head - pad);
            for (const k of kids) {
              if (!k.w) continue;
              if (k.leaf) {
                cell(k, k.id, `<b>${act} Art. ${esc(k.id)}</b> ${esc(k.heading)}<br>${k.modelled} of ${k.value} subdivision${k.value > 1 ? "s" : ""} modelled` +
                  (k.norms ? "" : "<br>not in the meaning layer"), () => { location.href = `index.html#${act}/${encodeURIComponent(k.id)}`; });
              } else {
                svg.append(S("rect", { x: k.x, y: k.y, width: k.w, height: k.h, class: "group", "stroke-opacity": depth === 0 ? 1 : 0.4 }));
                const t = S("text", { x: k.x + 3, y: k.y + 11, "font-size": 10.5, class: "mute" });
                if (depth < 2 && k.h > 40 && k.w > 60) { // same test as the header space in lay()
                  const lbl = k.label || "";
                  t.textContent = lbl.length * 6.1 > k.w ? lbl.slice(0, Math.max(0, Math.floor(k.w / 6.3) - 1)) + "…" : lbl;
                  svg.append(t);
                }
                lay(k, k.x, k.y, k.w, k.h, depth + 1);
              }
            }
          };
          lay(root, 0, 0, W, H, 0);
        }
        $("c-svg").replaceChildren(svg);
      };
      sel.onchange = draw;
      if (cov.some((c) => c.abbrev === pending.coverage)) sel.value = pending.coverage;
      draw();
      const tot = cov.reduce((t, c) => ({ a: t.a + c.articlesInForce, am: t.am + c.articlesModelled, n: t.n + c.norms, nm: t.nm + c.normsModelled, s: t.s + c.subdivisions }),
        { a: 0, am: 0, n: 0, nm: 0, s: 0 });
      const row = (cells, th) => el("tr", {}, ...cells.map((x) => el(th ? "th" : "td", {}, String(x))));
      $("c-table").replaceChildren(el("table", { class: "data" },
        row(["Act", "Articles in force", "Articles modelled", "Norms modelled", "Norms", "Subdivisions in force", "Share of subdivisions modelled"], true),
        ...cov.map((c) => row([c.abbrev, c.articlesInForce, c.articlesModelled, c.normsModelled, c.norms, fmt(c.subdivisions), pct(c.share)])),
        row(["All", fmt(tot.a), fmt(tot.am), fmt(tot.nm), fmt(tot.n), fmt(tot.s), pct(tot.nm / tot.s)], true)));
    },

    // --------------------------------------------------------- 3. findings
    async findings() {
      const [structure, norms, findings] = await Promise.all([load("structure"), load("norms"), load("findings")]);
      const fc = findingCounts(findings, structure, norms);
      const color = (f) => `var(--s${fc.families.indexOf(f) + 1}, var(--mute))`;
      const name = (f) => f[0].toUpperCase() + f.slice(1);
      $("f-legend").replaceChildren(...fc.families.map((f) => el("span", { style: `--c:${color(f)}` }, name(f))));
      const bases = Object.keys(fc.counts);
      const desc = { proved: "Shown by a Lean theorem.", mechanical: "Found by a mechanical check of the text.", reading: "A reading of the text, argued in the sources." };
      let rate = false;
      const val = (b, a, f) => (rate ? (fc.subdivisions[a] ? (1000 * fc.counts[b][a][f]) / fc.subdivisions[a] : 0) : fc.counts[b][a][f]);
      const total = (b, a) => fc.families.reduce((s, f) => s + val(b, a, f), 0);
      const draw = () => {
        const max = Math.max(...bases.flatMap((b) => fc.acts.map((a) => total(b, a)))) || 1;
        const step = rate ? niceStep(max) : Math.max(1, niceStep(max));
        const W = 360, L = 78, R = 34, RH = 19, T = 18, H = T + fc.acts.length * RH + 4;
        const x = (v) => L + (v / (Math.ceil(max / step) * step)) * (W - L - R);
        const panels = bases.map((b) => {
          const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": `Findings with basis ${b}, by act and family` });
          const grid = S("g", { class: "grid" });
          for (let v = 0; v <= Math.ceil(max / step) * step + 1e-9; v += step) {
            grid.append(S("line", { x1: x(v), x2: x(v), y1: T - 4, y2: H - 2 }),
              S("text", { x: x(v), y: 11, "text-anchor": "middle", class: "mute", "font-size": 10 }, rate ? fmt(v, step < 1 ? 1 : 0) : String(v)));
          }
          svg.append(grid);
          fc.acts.forEach((a, i) => {
            const y = T + i * RH;
            svg.append(S("text", { x: L - 6, y: y + 13, "text-anchor": "end", "font-size": 11 }, a));
            let acc = 0;
            for (const f of fc.families) {
              const v = val(b, a, f);
              if (!v) continue;
              const x0 = x(acc), x1 = x(acc + v);
              const r = S("rect", { x: x0, y: y + 3, width: Math.max(x1 - x0 - 2, 1), height: RH - 6, rx: 1.5, fill: color(f), tabindex: 0,
                "aria-label": `${a}, ${b}, ${f}: ${fc.counts[b][a][f]}` });
              hover(r, `<b>${a}</b> · ${b} · ${name(f)}<br>${fc.counts[b][a][f]} finding${fc.counts[b][a][f] > 1 ? "s" : ""}` +
                `<br>${fmt((1000 * fc.counts[b][a][f]) / (fc.subdivisions[a] || 1), 2)} per 1 000 of ${fmt(fc.subdivisions[a])} subdivisions`);
              const open = () => { location.href = `findings.html?act=${encodeURIComponent(a)}&family=${f}&basis=${b}`; };
              r.style.cursor = "pointer";
              r.addEventListener("click", open);
              r.addEventListener("keydown", (e) => { if (e.key === "Enter") open(); });
              svg.append(r);
              acc += v;
            }
            if (acc) svg.append(S("text", { x: x(acc) + 4, y: y + 13, "font-size": 10.5, class: "mute" }, rate ? fmt(acc, 1) : String(acc)));
          });
          return el("div", {}, el("h3", {}, name(b)), el("p", {}, desc[b] || ""), svg);
        });
        $("f-panels").replaceChildren(...panels);
        const head = el("tr", {}, el("th", {}, "Act"), ...bases.flatMap((b) => fc.families.map((f) => el("th", {}, `${name(b)}: ${f}`))));
        $("f-table").replaceChildren(el("table", { class: "data" }, head,
          ...fc.acts.map((a) => el("tr", {}, el("td", {}, a), ...bases.flatMap((b) => fc.families.map((f) => {
            const v = val(b, a, f);
            return el("td", {}, v ? (rate ? fmt(v, 2) : String(v)) : "");
          }))))));
      };
      const setRate = (v) => { rate = v; $("f-raw").setAttribute("aria-pressed", !v); $("f-rate").setAttribute("aria-pressed", v); draw(); };
      $("f-raw").onclick = () => setRate(false);
      $("f-rate").onclick = () => setRate(true);
      draw();
    },

    // ------------------------------------------------------------ 4. diffs
    async diffs() {
      const [structure, diffs] = await Promise.all([load("structure"), load("diffs")]);
      const actSel = $("d-act"), stepSel = $("d-step"), only = $("d-formal");
      const acts = structure.acts.map((a) => a.abbrev).filter((a) => diffs[a]?.length);
      actSel.replaceChildren(...acts.map((a) => el("option", { value: a }, a)));
      const steps = () => {
        stepSel.replaceChildren(...diffs[actSel.value].map((s, i) => el("option", { value: i },
          `${s.from} → ${s.to} (${s.changes.length})`)));
        // Start at the step with the most changes to formalized provisions, else the latest.
        const ss = diffs[actSel.value], nf = (s) => s.changes.filter((c) => c.models.length).length;
        stepSel.value = ss.reduce((b, s, i) => (nf(s) > nf(ss[b]) ? i : b), ss.length - 1);
      };
      const draw = () => {
        const step = diffs[actSel.value][stepSel.value];
        const list = step.changes.filter((c) => !only.checked || c.models.length);
        const nf = step.changes.filter((c) => c.models.length).length;
        $("d-sum").textContent = `${step.changes.length} changed article${step.changes.length === 1 ? "" : "s"} from ${step.from} to ${step.to}; ${nf} touch${nf === 1 ? "es" : ""} formalized provisions.`;
        $("d-list").replaceChildren(...list.map((c) => diffCard(actSel.value, c)));
      };
      actSel.onchange = () => { steps(); draw(); };
      stepSel.onchange = only.onchange = draw;
      steps(); draw();
      goto.diffs = (arg) => {
        const t = target(arg);
        if (!acts.includes(t.act)) { $("d-sum").textContent = `No changes of ${t.act} in the cached versions.`; $("d-list").replaceChildren(); return; }
        actSel.value = t.act; steps();
        const ss = diffs[t.act], has = (s) => s.changes.some((c) => c.art === t.art || c.from === t.art || c.to === t.art);
        const i = ss.map((s, k) => (has(s) ? k : -1)).filter((k) => k >= 0).pop();
        only.checked = false;
        if (i === undefined) { draw(); $("d-sum").textContent += ` Art. ${t.art} changes in none of them.`; return; }
        stepSel.value = i; draw();
        const card = [...$("d-list").children].find((c) => c.querySelector("h3 a")?.textContent === `Art. ${t.art}`);
        if (card) { card.classList.add("target"); card.scrollIntoView({ block: "start" }); }
      };
      if (pending.diffs) goto.diffs(pending.diffs);
    },

    // --------------------------------------------------------- 5. timeline
    async timeline() {
      const [structure, history, tl] = await Promise.all([load("structure"), load("history"), load("timeline")]);
      provisionTimeline(tl);
      const td = timelineData(history, structure.acts.map((a) => a.abbrev));
      const L = 90, R = 90, RH = 32, T = 24, W = 980, H = T + td.rows.length * RH + 6;
      const span = td.maxYear - td.minYear || 1;
      const x = (y) => L + ((y - td.minYear) / span) * (W - L - R - 10) + 5;
      const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": "Amendments per act and year" });
      const grid = S("g", { class: "grid" });
      for (let y = Math.ceil(td.minYear / 5) * 5; y <= td.maxYear; y += 5)
        grid.append(S("line", { x1: x(y), x2: x(y), y1: T - 6, y2: H }), S("text", { x: x(y), y: 12, "text-anchor": "middle", class: "mute", "font-size": 10 }, String(y)));
      svg.append(grid);
      const cursor = S("line", { class: "cursor", y1: T - 6, y2: H });
      const dots = [], counters = [];
      td.rows.forEach((r, i) => {
        const cy = T + i * RH + RH / 2;
        svg.append(S("text", { x: L - 8, y: cy + 4, "text-anchor": "end", "font-size": 11 }, r.act));
        for (const [y, evs] of [...r.years].sort((a, b) => a[0] - b[0])) {
          const kinds = {};
          for (const e of evs) kinds[e.kind] = (kinds[e.kind] || 0) + 1;
          const refs = [...new Set(evs.map((e) => e.as).filter(Boolean))];
          const c = S("circle", { cx: x(y), cy, r: 2 + Math.min(Math.sqrt(evs.length) * 1.4, 12), class: "tl-dot", tabindex: 0,
            "aria-label": `${r.act} ${y}: ${evs.length} notes` });
          hover(c, `<b>${r.act}, ${y}</b>: ${evs.length} note${evs.length > 1 ? "s" : ""}<br>` +
            Object.entries(kinds).map(([k, n]) => `${n} ${k}`).join(", ") +
            (refs.length ? `<br><span style="color:var(--mute)">${esc(refs.slice(0, 4).join("; "))}${refs.length > 4 ? "; …" : ""}</span>` : ""));
          dots.push([y, c]);
          svg.append(c);
        }
        const t = S("text", { x: W - R + 26, y: cy + 4, "font-size": 11, class: "mute" });
        counters.push([r, t]);
        svg.append(t);
      });
      svg.append(S("text", { x: W - R + 26, y: 12, "font-size": 10, class: "mute" }, "to date"), cursor);
      $("t-svg").replaceChildren(svg);
      $("t-note").textContent = td.undated ? td.undated > 1 ? `${td.undated} notes without a date (corrections) are not shown.` : "One note without a date (a correction) is not shown." : "";
      const slider = $("t-year");
      Object.assign(slider, { min: td.minYear, max: td.maxYear, step: 1, value: td.maxYear });
      const set = (year) => {
        slider.value = year; $("t-out").textContent = year;
        cursor.setAttribute("x1", x(year)); cursor.setAttribute("x2", x(year));
        for (const [y, c] of dots) { c.style.display = y <= year ? "" : "none"; c.classList.toggle("now", y === year); }
        for (const [r, t] of counters) t.textContent = String([...r.years].filter(([y]) => y <= year).reduce((s, [, e]) => s + e.length, 0));
      };
      let timer = null;
      const stop = () => { clearInterval(timer); timer = null; $("t-play").textContent = "Play"; };
      $("t-play").onclick = () => {
        if (timer) return stop();
        if (reduced.matches) { set(td.maxYear); return; } // no animation: show the end state at once
        let y = +slider.value >= td.maxYear ? td.minYear : +slider.value;
        set(y);
        $("t-play").textContent = "Pause";
        timer = setInterval(() => { if (++y > td.maxYear) return stop(); set(y); }, 350);
      };
      slider.oninput = () => { stop(); set(+slider.value); };
      reduced.addEventListener("change", () => { if (reduced.matches) stop(); });
      set(td.maxYear);
    },

    // ---------------------------------------------------------- 6. cantons
    cantons() {
      // Hand-placed schematic grid (column, row); not geodata.
      const TILES = { BS: [2, 0], BL: [3, 0], SH: [4, 0], TG: [5, 0],
        JU: [1, 1], SO: [2, 1], AG: [3, 1], ZH: [4, 1], SG: [5, 1], AR: [6, 1],
        NE: [1, 2], BE: [2, 2], LU: [3, 2], ZG: [4, 2], SZ: [5, 2], AI: [6, 2],
        VD: [0, 3], FR: [1, 3], OW: [2, 3], NW: [3, 3], UR: [4, 3], GL: [5, 3], GR: [6, 3],
        GE: [0, 4], VS: [2, 4], TI: [4, 4] };
      const PRESETS = {
        tie: ["ZH", "BE", "LU", "UR", "SZ", "ZG", "FR", "SO", "SH", "SG", "GR", "OW"], // 11 + ½
        yes: CANTONS, no: [],
        split: ["ZH", "BE", "BS", "BL", "VD", "GE", "NE", "JU", "TI"],
      };
      const yesSet = new Set(PRESETS.tie);
      const Z = 64, G = 4, svg = S("svg", { viewBox: `0 0 ${7 * Z + 10} ${5 * Z + 10}`, role: "group", "aria-label": "Cantons" });
      svg.style.maxWidth = "520px";
      const tiles = new Map();
      for (const c of CANTONS) {
        const [cx, cy] = TILES[c], half = HALF_VOTE.has(c);
        const g = S("g", { class: "tile", tabindex: 0, role: "switch" });
        const lab = S("text", { x: 5 + cx * Z + Z / 2, y: 5 + cy * Z + Z / 2 + 1, "text-anchor": "middle", "font-weight": 600, "font-size": 15 }, c);
        const sub = S("text", { x: 5 + cx * Z + Z / 2, y: 5 + cy * Z + Z / 2 + 18, "text-anchor": "middle", "font-size": 11 });
        g.append(S("rect", { x: 5 + cx * Z + G / 2, y: 5 + cy * Z + G / 2, width: Z - G, height: Z - G, rx: 4 }), lab, sub);
        if (half) g.append(S("text", { x: 5 + cx * Z + Z - 8, y: 5 + cy * Z + 16, "text-anchor": "end", "font-size": 11 }, "½"));
        const toggle = () => { yesSet.has(c) ? yesSet.delete(c) : yesSet.add(c); update(); };
        g.onclick = toggle;
        g.onkeydown = (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); toggle(); } };
        tiles.set(c, [g, sub]);
        svg.append(g);
      }
      $("k-svg").replaceChildren(svg);
      const halves = (h) => (h % 2 ? `${(h - 1) / 2}½` : String(h / 2));
      const update = () => {
        for (const [c, [g, sub]] of tiles) {
          const y = yesSet.has(c);
          g.setAttribute("class", "tile " + (y ? "yes" : "no"));
          g.setAttribute("aria-checked", y);
          g.setAttribute("aria-label", `${c}${HALF_VOTE.has(c) ? " (half vote)" : ""}: ${y ? "yes" : "no"}`);
          sub.textContent = y ? "Yes" : "No";
        }
        let yv = $("k-yes").value, nv = $("k-no").value;
        if (!/^\d+$/.test(yv)) yv = "0"; if (!/^\d+$/.test(nv)) nv = "0";
        const r = doubleMajority(yesSet, yv, nv);
        const out = $("k-out");
        out.className = "out " + (r.accepted ? "ok" : r.tie ? "warn" : "bad");
        out.replaceChildren(
          el("div", {}, el("b", {}, "People: "), r.people ? "majority yes" : "no majority",
            ` (${fmt(+yv)} yes to ${fmt(+nv)} no${BigInt(yv) === BigInt(nv) ? "; a tie is not a majority" : ""}).`),
          el("div", {}, el("b", {}, "Cantons: "), `${halves(r.yesHalves)} yes to ${halves(r.noHalves)} no — `,
            r.cantons ? "majority yes." : r.tie ? "tie, so no majority of the cantons." : "no majority."),
          el("div", {}, el("b", {}, "Result: "), r.accepted ? "accepted (Art. 142 Abs. 2)." :
            `rejected: ${!r.people && !r.cantons ? "neither majority" : !r.people ? "the popular majority is missing" : "the majority of the cantons is missing"}.`),
          ...(r.tie ? [el("p", { style: "margin:.4rem 0 0" }, "With 11½ cantonal votes on each side, neither side has more than half of the 23 votes. " +
            "Since Abs. 2 requires a majority of the cantons in favour, a tie counts against the proposal, however large the popular yes.")] : []));
      };
      for (const b of document.querySelectorAll("[data-preset]")) {
        b.onclick = () => {
          yesSet.clear();
          for (const c of PRESETS[b.dataset.preset]) yesSet.add(c);
          if (b.dataset.preset === "split") { $("k-yes").value = 1250000; $("k-no").value = 1150000; }
          if (b.dataset.preset === "no") { $("k-yes").value = 1000000; $("k-no").value = 1400000; }
          if (b.dataset.preset === "yes") { $("k-yes").value = 1400000; $("k-no").value = 1000000; }
          update();
        };
      }
      $("k-yes").oninput = $("k-no").oninput = update;
      update();
    },

    // --------------------------------------------------------- 7. revision
    revision() {
      const W = 920, H = 560;
      const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": "Routes to a total or partial revision of the Federal Constitution" },
        S("defs", {}, S("marker", { id: "r-arr", viewBox: "0 0 10 10", refX: 9, refY: 5, markerWidth: 8, markerHeight: 8, markerUnits: "userSpaceOnUse", orient: "auto" },
          S("path", { d: "M0,0 L10,5 L0,10 z", style: "fill:var(--mute)" }))));
      const wrap = (s, w) => {
        const max = Math.floor(w / 6.9), lines = [];
        let line = "";
        for (const word of s.split(" ")) {
          if (line && (line + " " + word).length > max) { lines.push(line); line = word; } else line = line ? line + " " + word : word;
        }
        return [...lines, line];
      };
      const box = (x, y, w, h, text, cls = "") => {
        const g = S("g", { class: "box " + cls });
        g.append(S("rect", { x, y, width: w, height: h, rx: 5 }));
        const lines = text.replace(/(Art\.|Abs\.|Bst\.|100) /g, "$1\u00a0").split("\n").flatMap((t) => wrap(t, w - 12));
        const y0 = y + h / 2 - ((lines.length - 1) * 14) / 2 + 4;
        lines.forEach((l, i) => g.append(S("text", { x: x + w / 2, y: y0 + i * 14, "text-anchor": "middle", "font-size": 12 }, l)));
        svg.append(g);
      };
      const arrow = (d, label, lx, ly) => {
        svg.append(S("path", { d, class: "arrow", "marker-end": "url(#r-arr)" }));
        if (label) svg.append(S("text", { x: lx, y: ly, "font-size": 11, class: "mute halo" }, label));
      };
      box(260, 8, 400, 40, "Art. 192: the Constitution may be revised totally or partially at any time.");
      box(40, 58, 380, 22, "Total revision (Art. 193)", "head");
      box(500, 58, 380, 22, "Partial revision (Art. 194)", "head");
      // total revision
      box(40, 90, 175, 70, "Popular initiative: 100 000 voters within 18 months (Art. 138)");
      box(245, 90, 175, 70, "Proposed by a Council or decreed by the Federal Assembly (Art. 193 Abs. 1)");
      box(40, 190, 280, 62, "Vote of the People alone on whether to proceed (Art. 193 Abs. 2, 140 Abs. 2 Bst. a, c)", "vote");
      box(40, 290, 280, 48, "If the People agree, both Councils are elected anew (Art. 193 Abs. 3)");
      box(40, 370, 380, 48, "The Federal Assembly drafts the revised Constitution; mandatory international law binds (Art. 193 Abs. 4)");
      arrow("M127,160 L127,188");
      arrow("M300,160 L250,188", "Councils disagree", 282, 182);
      arrow("M180,252 L180,288");
      arrow("M180,338 L180,368");
      arrow("M390,160 L390,368", "Councils agree", 396, 270);
      // partial revision
      box(500, 90, 175, 70, "Popular initiative: 100 000 voters within 18 months (Art. 139 Abs. 1)");
      box(705, 90, 175, 70, "Decreed by the Federal Assembly (Art. 194 Abs. 1)");
      box(500, 182, 250, 70, "Unity of form and subject matter, mandatory international law: else invalid (Art. 139 Abs. 3, 194 Abs. 2–3)");
      box(500, 277, 180, 108, "General proposal: if the Assembly rejects it, the People alone decide; then the Assembly drafts (Art. 139 Abs. 4)");
      box(695, 277, 185, 108, "Formulated draft: submitted with the Assembly's recommendation, possibly with a counter-draft (Art. 139 Abs. 5, 139b)");
      arrow("M587,160 L587,180");
      arrow("M560,252 L560,275");
      arrow("M720,252 L770,275");
      arrow("M880,125 L905,125 L905,452 L722,452");
      arrow("M587,385 L587,428");
      arrow("M785,385 L785,405 L700,405 L700,428");
      // common end
      box(200, 430, 520, 44, "Mandatory referendum of the People and the Cantons (Art. 140 Abs. 1 Bst. a)", "vote");
      box(200, 500, 520, 44, "In force once accepted by the People and the Cantons (Art. 195, 142 Abs. 2)", "vote");
      arrow("M230,418 L230,428");
      arrow("M460,474 L460,498");
      $("r-svg").replaceChildren(svg);
    },

    // ------------------------------------------------------------ 8. FINMA tasks
    async finma() {
      const d = await load("finma");
      const acts = [...new Set(d.clauses.map((c) => c.act))];
      // Bars: per act, paragraphs named by an ordinance and named by none.
      const W = 640, L = 92, R = 60, RH = 20, T = 20, H = T + acts.length * RH + 6;
      const max = Math.max(...acts.map((a) => d.clauses.filter((c) => c.act === a).length));
      const step = niceStep(max);
      const top = Math.ceil(max / step) * step;
      const x = (v) => L + (v / top) * (W - L - R);
      const svg = S("svg", { viewBox: `0 0 ${W} ${H}`, role: "img", "aria-label": "FINMA rule-making paragraphs per act: named by a FINMA ordinance, by a circular only, or by neither" });
      const grid = S("g", { class: "grid" });
      for (let v = 0; v <= top; v += step) grid.append(S("line", { x1: x(v), x2: x(v), y1: T - 4, y2: H - 2 }),
        S("text", { x: x(v), y: 12, "text-anchor": "middle", class: "mute", "font-size": 10 }, String(v)));
      svg.append(grid);
      acts.forEach((a, i) => {
        const y = T + i * RH, cs = d.clauses.filter((c) => c.act === a);
        const named = cs.filter((c) => c.by.length).length;
        const circ = cs.filter((c) => !c.by.length && (c.circulars || []).length).length, none = cs.length - named - circ;
        svg.append(S("text", { x: L - 6, y: y + 13, "text-anchor": "end", "font-size": 11 }, a));
        const seg = (from, n, fill) => S("rect", { x: x(from), y: y + 3, width: Math.max(x(from + n) - x(from) - 1, n ? 1 : 0), height: RH - 6, rx: 1.5, fill, tabindex: 0 });
        const r1 = seg(0, named, "var(--s1)"), r3 = seg(named, circ, "var(--s3)"), r2 = seg(named + circ, none, "var(--q1)");
        for (const r of [r1, r3, r2]) {
          hover(r, `<b>${a}</b><br>${cs.length} paragraph${cs.length > 1 ? "s" : ""} with a FINMA task<br>${named} named by a FINMA ordinance<br>${circ} by a circular only<br>${none} by neither`);
          r.style.cursor = "pointer";
          r.addEventListener("click", () => { $("m-act").value = a; draw(); });
        }
        svg.append(r1, r3, r2, S("text", { x: x(cs.length) + 4, y: y + 13, "font-size": 10.5, class: "mute" }, `${named + circ} / ${cs.length}`));
      });
      svg.style.maxWidth = "760px";
      $("m-svg").replaceChildren(el("div", { class: "legend" },
        el("span", { style: "--c:var(--s1)" }, "named by a FINMA ordinance"), el("span", { style: "--c:var(--s3)" }, "by a FINMA circular only"),
        el("span", { style: "--c:var(--q1)" }, "by neither")), svg);
      $("m-act").replaceChildren(el("option", { value: "" }, "All acts"), ...acts.map((a) => el("option", { value: a }, a)));
      if (acts.includes(pending.finma)) $("m-act").value = pending.finma;
      const cite = (act, site) => {
        const [art, ...p] = site.split("/");
        return `Art. ${art}${p.length ? " Abs. " + p.join(" ") : ""} ${act}`;
      };
      const draw = () => {
        const a = $("m-act").value, show = $("m-show").value;
        const kind = (c) => c.by.length ? "named" : (c.circulars || []).length ? "circular" : "unnamed";
        const cs = d.clauses.filter((c) => (!a || c.act === a) && (show === "all" || kind(c) === show));
        $("m-count").textContent = `${cs.length} paragraph${cs.length === 1 ? "" : "s"}`;
        $("m-list").replaceChildren(...cs.map((c) => {
          const ords = [...new Set(c.by.map((b) => b.ordinance))];
          return el("div", { class: "task" },
            el("div", {}, el("a", { class: "where", href: `index.html#${c.act}/${encodeURIComponent(c.site.split("/")[0])}` }, cite(c.act, c.site)),
              c.heading ? " " + c.heading : "", el("span", { class: "badge" }, c.kind === "rules" ? "FINMA makes rules" : "Federal Council may authorise FINMA")),
            el("div", {}, el("q", {}, c.sentence)),
            el("div", { class: "by" }, ords.length
              ? "Named as basis by " + ords.map((o) => `${o} (${c.by.filter((b) => b.ordinance === o).map((b) => b.where === "Ingress" ? "ingress" : b.where).filter((v, i, xs) => xs.indexOf(v) === i).join(", ")})`).join("; ")
              : "Named as basis by no FINMA ordinance in the federal collection."),
            (c.circulars || []).length ? el("div", { class: "by" }, "Legal basis of FINMA circular " + c.circulars.map((x) => "FINMA-RS " + x).join(", ")) : "");
        }));
      };
      $("m-act").onchange = $("m-show").onchange = draw;
      draw();
      const row = (cells, th) => el("tr", {}, ...cells.map((v) => el(th ? "th" : "td", {}, String(v))));
      $("m-other").replaceChildren(el("table", { class: "data" }, row(["FINMA ordinance", "Where", "Cites"], true),
        ...d.otherBases.map((b) => row([b.ordinance, b.where === "Ingress" ? "ingress" : b.where, `Art. ${b.art}${b.path ? " " + b.path : ""} ${b.act}`]))));
      // The circulars: dates, bases, and the citations that do not resolve.
      const c = (await load("circulars")).circulars;
      const FAULT = { noArticle: "no such article", noSubdivision: "the article has no such subdivision", repealed: "repealed", noAct: "act not in force" };
      const path = (p) => p ? " " + p.split("/").map((s, i) => /^\d/.test(s) ? (i ? "Ziff. " : "Abs. ") + s : "Bst. " + s).join(" ") : "";
      $("m-circ").replaceChildren(el("table", { class: "data" },
        row(["Circular", "Title", "In force", "Last change", "Legal bases", "Failing citations"], true),
        ...c.map((x) => el("tr", {}, el("td", {}, el("a", { href: x.url, rel: "noopener" }, "FINMA-RS " + x.id)), el("td", {}, x.title),
          el("td", {}, x.inForceFrom), el("td", {}, x.lastChange || ""),
          el("td", {}, x.bases.map((b) => b.act).filter((v, i, xs) => v && xs.indexOf(v) === i).join(", ")),
          el("td", {}, String(x.faults.length))))));
      $("m-cfaults").replaceChildren(...c.flatMap((x) => x.faults.map((f) => el("div", { class: "task" },
        el("div", {}, el("b", {}, `FINMA-RS ${x.id}, ${f.at}`), ` cites «${f.text}»`),
        el("div", { class: "by" }, f.fault === "noAct" ? `${f.act}: ${FAULT.noAct}.`
          : `Art. ${f.art}${path(f.path)} ${f.act}: ${FAULT[f.fault]}` + (f.lastResolved ? `; it resolved in the version of ${f.lastResolved}.` : ".")),
        f.note ? el("div", { class: "by" }, f.note) : ""))),
        ...c.flatMap((x) => x.imprecise.map((f) => el("div", { class: "task" },
          el("div", {}, el("b", {}, `FINMA-RS ${x.id}, ${f.at}`), ` cites «${f.text}»`),
          el("div", { class: "by" }, `Imprecise, not failing: Art. ${f.art} ${f.act} has letter ${f.path} in Abs. ${f.paragraphs.join(" and Abs. ")}; the paragraph is left out.`)))));
    },
    // ------------------------------------------------------------ 9. the law ahead
    async upcoming(which) {
      const first = await load("upcoming");
      const steps = first.steps || [first.date];
      const date = which || (steps.includes(pending.upcoming) ? pending.upcoming : steps[0]);
      const u = date === steps[0] ? first : await load("upcoming-" + date.slice(0, 4));
      const row = (cells, th) => el("tr", {}, ...cells.map((v) => el(th ? "th" : "td", {}, v instanceof Node ? v : String(v))));
      const long = (iso) => new Date(iso + "T00:00:00Z").toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
      $("u-date").textContent = long(u.date);
      $("u-steps").replaceChildren(...steps.map((d) => el("button", { type: "button", "aria-pressed": String(d === date),
        onclick: () => render.upcoming(d) }, long(d))));
      const before = u.baseline ? "the law of " + long(u.baseline) : "the law in force";
      $("u-baseline").textContent = before;
      // A version Fedlex has not published: how it was built, from what, by which act.
      function builtNote(c) {
        const b = c.built, t = b.builderTests || {};
        const links = (b.amending || []).flatMap((a, i) => [i ? ", " : "", el("a", { href: a.url, rel: "noopener" }, "AS " + a.as)]);
        return el("div", { class: "by" },
          el("p", {}, el("strong", {}, `${c.act} of ${c.then}: built, not published by Fedlex yet. `),
            `Fedlex lists the version but not its text, so tools/consolidate.py builds it: ${b.how || ""}. `,
            ...(links.length ? [b.method === "lapse" ? "The act whose provisions lapse: " : "Amending act: ", ...links, ". "] : []),
            b.why ? `Why this date: ${b.why} ` : "",
            (b.articles || []).length ? `Articles changed: ${b.articles.map((a) => "Art. " + a).join(", ")}. ` : "",
            t.provisions ? `On the amendments whose result Fedlex has published, the builder gives the published text for ${t.agree} of ${t.provisions} provisions (results/builder-tests.json). ` : "",
            "When Fedlex publishes the text, tools/fetch.py --upcoming takes it instead."));
      }
      $("u-tasknote").hidden = date !== steps[0];
      $("u-changes").replaceChildren(el("table", { class: "data" },
        row(["Act", "SR", u.baseline ? "Before" : "In force now", "From", "Articles", "Its own citations that fail"], true),
        ...u.changes.map((c) => row([c.act, c.sr, c.new ? "not yet" : c.now,
          c.built ? el("span", {}, c.then + " ", el("span", { class: "mute" }, "(built: " + c.built.from.join(" + ") + ")")) : c.then,
          c.articles,
          c.internalFaults.length ? c.internalFaults.map((f) => `Art. ${f.site} «${f.text.length > 40 ? f.text.slice(0, 40) + "…" : f.text}»` + (f.new ? " (new)" : " (fails today too)")).join("; ") : "none"]))),
        ...u.changes.filter((c) => c.built).map((c) => builtNote(c)));
      const path = (p) => p ? " " + p.split("/").map((s, i) => /^\d/.test(s) ? (i ? "Ziff. " : "Abs. ") + s : "Bst. " + s).join(" ") : "";
      const lang = Object.entries(u.languages.summary).flatMap(([a, v]) => Object.entries(v).filter(([, x]) => x.differences).map(([l, x]) => `${a} ${l === "FRA" ? "French" : "Italian"}: ${x.differences}`));
      const items = [
        [u.crossNew.length, `citations between the acts that resolve in ${before} and will not`, u.crossNew.map((x) => `${x.site} «${x.text}» → Art. ${x.art} ${x.path} ${x.act}`)],
        [(u.crossFixed || []).length + (u.crossGone || []).length, `citations between the acts that fail in ${before} and will not: they resolve, or the amendment rewrites or removes them`,
          [...(u.crossFixed || []), ...(u.crossGone || [])].map((x) => `${x.site} «${x.text}» → Art. ${x.art} ${x.path} ${x.act} (${x.fault})`)],
        [u.circularsNew.length, "citations in the circulars that stay in force that will no longer resolve", u.circularsNew.map((x) => `FINMA-RS ${x.circular}, ${x.at}: «${x.text}» ${x.act}`)],
        [u.formalizedGone.length, "formalized provisions that will be repealed", u.formalizedGone.map((x) => `Art. ${x.art} ${x.path} ${x.act} (${x.module})`)],
        [u.formalizedChanged.length, "formalized provisions that will be reworded; see below", []],
        [u.quotesChanged.length, `quotations in the Lean modules that the new texts no longer contain (they quote ${before})`, u.quotesChanged.map((x) => `${x.module}:${x.line} (${x.act})`)],
        [lang.length, (lang.length === 1 ? "act whose" : "acts whose") + " French or Italian structure differs from the German", lang],
        ...(() => { const fa = Object.entries(u.formalizedAhead || {}).flatMap(([a, v]) => v.map(([x, y]) => `Art. ${x}${path(y)} ${a}`));
          return [[fa.length, "provisions of this date already formalized in the Lean modules, checked against the text of this date", fa]]; })(),
      ];
      $("u-summary").replaceChildren(...items.map(([n, what, list]) => el("div", { class: "task" },
        el("div", {}, el("b", {}, n ? String(n) : "None"), " " + what + "."),
        ...(list.length ? [el("div", { class: "by" }, list.join("; "))] : []))));
      $("u-formal").replaceChildren(...(u.formalizedChanged.length ? u.formalizedChanged.map((x) => el("div", { class: "task" },
        el("div", {}, el("b", {}, `Art. ${x.art}${path(x.path)} ${x.act}`), `, formalized in ${x.module}`),
        el("div", { class: "by" }, x.formalizedAhead ? "The module formalizes the new wording too, checked against the version of " + long(u.date) + "." : "The new wording is not formalized yet.")))
        : [el("p", { class: "mute" }, "None.")]));
      const prov = u.provisions || {};
      const pacts = Object.keys(prov).filter((a) => prov[a].length);
      const pSel = $("u-pact"), pOnly = $("u-pformal");
      pSel.replaceChildren(el("option", { value: "" }, "all acts"), ...pacts.map((a) => el("option", { value: a }, `${a} (${prov[a].length})`)));
      const drawP = () => {
        const list = pacts.filter((a) => !pSel.value || a === pSel.value)
          .flatMap((a) => prov[a].filter((c) => !pOnly.checked || c.models.length).map((c) => [a, c]));
        const n = pacts.reduce((s, a) => s + prov[a].length, 0);
        $("u-psum").textContent = `${n} articles of acts in force change on ${long(u.date)} (new acts are not shown); ${list.length} shown.`;
        $("u-plist").replaceChildren(...list.map(([a, c]) => {
          const card = diffCard(a, c);
          card.querySelector("h3").prepend(a + " ");
          return card;
        }));
      };
      pSel.onchange = pOnly.onchange = drawP;
      drawP();
      const t = u.tasks;
      const k = [["namedByOrdinance", "named by a FINMA ordinance"], ["circularOnly", "by a circular only"], ["wholeActOnly", "by an ordinance resting on the whole act"], ["neither", "by neither"]];
      $("u-tasks").replaceChildren(el("table", { class: "data" }, row(["Paragraphs giving FINMA rules to make", u.baseline ? long(u.baseline) : "Today", long(u.date)], true),
        row(["all", t.now.clauses, t.then.clauses]), ...k.map(([f, l]) => row([l, t.now[f] ?? 0, t.then[f] ?? 0]))));
      const word = { ordinance: "an ordinance", circular: "a circular only", wholeAct: "an ordinance on the whole act", neither: "neither", absent: "not in the act" };
      $("u-moves").replaceChildren(el("details", {}, el("summary", {}, `${t.moves.length} paragraphs that change place`),
        ...t.moves.map((m) => el("div", { class: "task" },
          el("div", {}, el("b", {}, `Art. ${m.site.split("/")[0]}${path(m.site.split("/").slice(1).join("/"))} ${m.act}`), `: ${word[m.now]} → ${word[m.then]}` + (m.by.length ? ` (${m.by.join(", ")})` : "")),
          el("div", {}, el("q", {}, m.sentence))))));
      $("u-circ").replaceChildren(...(u.circularsRepealed.length ? [] : [el("p", { class: "mute" }, "None.")]), ...u.circularsRepealed.map((c) => el("div", { class: "task" },
        el("div", {}, el("b", {}, `FINMA-RS ${c.id}`), ` ${c.title}: replaced by the ${c.by}`),
        el("div", { class: "by" }, el("a", { href: c.source, rel: "noopener" }, "FINMA's announcement"),
          c.faultsNow ? `; ${c.faultsNow} of its citations do not resolve today` : ""))));
    },
  };

  // A card with an article's text before and after, the changed words marked.
  const KIND = { reworded: "reworded", restructured: "restructured", added: "added", repealed: "repealed", reinstated: "reinstated", removed: "removed", moved: "moved" };
  const words = (ops, side, full) => {
    const keep = side === "before" ? "-" : "+";
    const out = [];
    let run = [];
    const flush = () => {
      if (!run.length) return;
      if (!full && run.length > 40) out.push(run.slice(0, 12).join(" ") + " ", el("span", { class: "gap" }, `… ${run.length - 24} unchanged words … `), run.slice(-12).join(" ") + " ");
      else out.push(run.join(" ") + " ");
      run = [];
    };
    for (const [op, w] of ops) {
      if (op === "=") run.push(w);
      else if (op === keep) { flush(); out.push(el(side === "before" ? "del" : "ins", {}, w), " "); }
    }
    flush();
    if (!ops.some(([op]) => op !== "=") && ops.length) out.push(el("span", { class: "gap" }, "(wording unchanged; the subdivisions changed)"));
    return out.length ? out : [el("span", { class: "gap" }, "(no text)")];
  };

  function diffCard(act, c) {
    const ops = wordDiff(c.before || "", c.after || "");
    const cols = el("div", { class: "cols" });
    let full = false;
    const fill = () => cols.replaceChildren(el("div", {}, el("h4", {}, "Before"), ...words(ops, "before", full)),
      el("div", {}, el("h4", {}, "After"), ...words(ops, "after", full)));
    fill();
    const card = el("article", { class: "diff" + (c.models.length ? " formal" : "") },
      el("h3", {}, el("a", { href: `index.html#${act}/${encodeURIComponent(c.art)}` }, `Art. ${c.art}`), c.heading ? " " + c.heading : "",
        el("span", { class: "badge" }, (KIND[c.kind] || c.kind) + (c.from ? ` from Art. ${c.from}` : c.to ? ` → Art. ${c.to}` : "")),
        ...(c.models.length ? [el("span", { class: "badge fault" }, "formalized: " + c.models.join(", "))] : [])),
      cols);
    if (ops.length > 40 && ops.some(([o], i) => o === "=" && i > 40)) {
      const b = el("button", {}, "Show full text");
      b.onclick = () => { full = !full; b.textContent = full ? "Shorten" : "Show full text"; fill(); };
      card.append(b);
    }
    return card;
  }

  // The timeline of one formalized provision.
  function provisionTimeline(tl) {
    const byAct = {};
    for (const p of tl.provisions) (byAct[p.act] ||= []).push(p);
    const actSel = $("t-act"), provSel = $("t-prov"), moving = $("t-moving");
    const moves = (p) => p.nextChange || p.events.some((e) => e.kind === "proposed");
    const path = (p) => p ? " " + p.split("/").map((s, i) => /^\d/.test(s) ? (i ? "Ziff. " : "Abs. ") + s : "Bst. " + s).join(" ") : "";
    const label = (p) => `Art. ${p.art}${path(p.path)}`;
    const fillActs = () => {
      const acts = Object.keys(byAct).filter((a) => !moving.checked || byAct[a].some(moves));
      const keep = actSel.value;
      actSel.replaceChildren(...acts.map((a) => el("option", { value: a }, a)));
      if (acts.includes(keep)) actSel.value = keep;
    };
    const fillProvs = () => {
      const ps = (byAct[actSel.value] || []).filter((p) => !moving.checked || moves(p));
      provSel.replaceChildren(...ps.map((p, i) => el("option", { value: byAct[actSel.value].indexOf(p) }, label(p))));
    };
    const long = (iso) => new Date(iso + "T00:00:00Z").toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
    const draw = () => {
      const p = (byAct[actSel.value] || [])[provSel.value];
      if (!p) { $("t-one").replaceChildren(el("p", { class: "mute" }, "None.")); return; }
      const what = (e) => e.kind === "text"
        ? `${e.which === "ahead" ? "version ahead" : e.which === "inForce" ? "version in force" : "earlier version"}: ` +
          (e.status === "absent" ? "not in the act" : e.status === "repealed" ? "repealed" : e.first ? "in force" : e.changed ? "wording changed" : "same wording")
        : e.kind === "proposed" ? `draft (${e.stage}) ${e.step}: ${e.heading}` : `${e.kind}${e.as ? ", " + e.as : ""}${e.adopted ? ", adopted " + long(e.adopted) : ""}`;
      $("t-one").replaceChildren(
        el("p", {}, el("b", {}, `${label(p)} ${p.act}`), `, formalized in ${p.modules.join(", ")}. Wording in force since `,
          el("b", {}, (p.sinceAtLatest ? "at latest " : "") + long(p.since)),
          p.nextChange ? `; changes on ${long(p.nextChange)}.` : "."),
        el("table", { class: "data" }, el("tr", {}, el("th", {}, "Date"), el("th", {}, "Event")),
          ...p.events.map((e) => el("tr", { class: e.changed || (e.kind !== "text" && e.kind !== "proposed") ? "" : "mute" },
            el("td", {}, e.date), el("td", {}, what(e))))));
    };
    actSel.onchange = () => { fillProvs(); draw(); };
    provSel.onchange = draw;
    moving.onchange = () => { fillActs(); fillProvs(); draw(); };
    fillActs(); fillProvs(); draw();
    goto.timeline = (arg) => {
      const t = target(arg), ps = byAct[t.act] || [];
      const k = [ps.findIndex((p) => p.art === t.art && p.path === t.path), ps.findIndex((p) => p.art === t.art)].find((x) => x >= 0);
      if (k === undefined) {
        $("t-one").replaceChildren(el("p", { class: "mute" }, `Art. ${t.art}${t.path ? " (" + t.path + ")" : ""} ${t.act} is not among the formalized provisions this view follows.`));
        return;
      }
      moving.checked = false; fillActs(); actSel.value = t.act; fillProvs(); provSel.value = k; draw();
      $("t-one").scrollIntoView({ block: "start" });
    };
    if (pending.timeline) goto.timeline(pending.timeline);
  }

  function niceStep(max) {
    const raw = max / 4, p = 10 ** Math.floor(Math.log10(raw || 1)), m = raw / p;
    return (m <= 1 ? 1 : m <= 2 ? 2 : m <= 5 ? 5 : 10) * p;
  }

  show(location.hash.slice(1) || "graph");
}
