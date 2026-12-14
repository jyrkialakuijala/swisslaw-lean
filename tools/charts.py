#!/usr/bin/env python3
"""Static charts (SVG and PNG) with a written takeaway each, for the README
and for readers without JavaScript. The interactive versions are in
docs/views.html.

  python3 -I tools/charts.py           -> docs/media/*.svg, *.png (PNG via ffmpeg/librsvg)
"""
import json, pathlib, subprocess
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "media"
INK, MUTE, LINE, BG = "#1d1d1f", "#6b6b70", "#e3e3e6", "#ffffff"
# Okabe–Ito, colour-blind safe
FAMILY = {"reference": "#0072B2", "numbering": "#E69F00", "wording": "#009E73", "logic": "#CC79A7", "outdated": "#56B4E9"}


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")


def svg(w, h, body, title, takeaway):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" font-family="sans-serif">'
            f'<rect width="{w}" height="{h}" fill="{BG}"/>'
            f'<text x="30" y="40" font-size="22" font-weight="600" fill="{INK}">{esc(title)}</text>'
            f'<text x="30" y="66" font-size="14" fill="{MUTE}">{esc(takeaway)}</text>{body}</svg>')


def write(name, content):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.svg").write_text(content)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(OUT / f"{name}.svg"), "-frames:v", "1",
                    str(OUT / f"{name}.png")], check=True)


def findings_chart(acts):
    rows = json.loads((ROOT / "docs" / "data" / "findings.json").read_text())
    bases = ["proved", "mechanical", "reading"]
    panel_w, x0, row_h = 300, 120, 24
    # The longest row, with its count after it, stays inside its panel.
    longest = max(Counter((r["basis"], r["act"]) for r in rows).values(), default=1)
    unit = min(18, (panel_w - 30) / longest)
    body = []
    for j, b in enumerate(bases):
        px = x0 + j * (panel_w + 20)
        n_b = sum(1 for r in rows if r["basis"] == b)
        body.append(f'<text x="{px}" y="104" font-size="15" font-weight="600" fill="{INK}">{b} ({n_b})</text>')
        for i, ab in enumerate(acts):
            y = 116 + i * row_h
            if j == 0:
                body.append(f'<text x="{x0 - 10}" y="{y + 16}" text-anchor="end" font-size="13" fill="{INK}">{esc(ab)}</text>')
            body.append(f'<line x1="{px}" y1="{y + row_h - 2}" x2="{px + panel_w}" y2="{y + row_h - 2}" stroke="{LINE}"/>')
            c = Counter(r["family"] for r in rows if r["basis"] == b and r["act"] == ab)
            x = px
            for fam, col in FAMILY.items():
                if c[fam]:
                    w = c[fam] * unit
                    body.append(f'<rect x="{x:.1f}" y="{y + 4}" width="{w:.1f}" height="15" fill="{col}"><title>{ab} {fam}: {c[fam]}</title></rect>')
                    x += w
            if sum(c.values()):
                body.append(f'<text x="{x + 5:.1f}" y="{y + 16}" font-size="12" fill="{MUTE}">{sum(c.values())}</text>')
    ly = 116 + len(acts) * row_h + 20
    lx = x0
    for fam, col in FAMILY.items():
        body.append(f'<rect x="{lx}" y="{ly}" width="14" height="14" fill="{col}"/><text x="{lx + 20}" y="{ly + 12}" font-size="13" fill="{INK}">{fam}</text>')
        lx += 130
    n = {b: sum(1 for r in rows if r["basis"] == b) for b in bases}
    top = Counter(r["act"] for r in rows if r["basis"] == "proved").most_common(1)[0]
    take = (f"{n['proved']} findings carry a Lean proof, {n['mechanical']} come from mechanical detectors, "
            f"{n['reading']} rest on a reading; most proved ones are in the {top[0]} ({top[1]}). The three are never added up.")
    write("findings", svg(x0 + 3 * (panel_w + 20) + 10, ly + 40, "".join(body), "Findings by act, family and basis", take))


def true_on(f, day):
    """Whether a finding holds on `day` (as the explorer's «True on» filter decides)."""
    return not ((f.get("textSince") and f["textSince"] > day) or (f.get("closedIn") and f["closedIn"] <= day))


def years_chart(acts):
    """Acts × years: the findings true of the law on 1 January of each year (docs/data/explore.json)."""
    rows = json.loads((ROOT / "docs" / "data" / "explore.json").read_text())
    years = list(range(2010, 2030))
    shown = [ab for ab in acts if any(r["act"] == ab for r in rows)]
    shown += sorted({r["act"] for r in rows} - set(shown))     # acts of a later date (LiqV-FINMA)
    grid = {(ab, y): sum(1 for r in rows if r["act"] == ab and true_on(r, f"{y}-01-01")) for ab in shown for y in years}
    top = max(grid.values())
    x0, cw, row_h = 120, 34, 22
    body = []
    for j, y in enumerate(years):
        body.append(f'<text x="{x0 + j * cw + cw / 2}" y="104" text-anchor="middle" font-size="11" fill="{MUTE}">'
                    f'{"’" + str(y)[2:] if j else y}</text>')
    for i, ab in enumerate(shown):
        yy = 112 + i * row_h
        body.append(f'<text x="{x0 - 10}" y="{yy + 15}" text-anchor="end" font-size="13" fill="{INK}">{esc(ab)}</text>')
        for j, y in enumerate(years):
            n = grid[(ab, y)]
            if n:
                # At most 0.80: dark ink on the cell keeps a contrast of 4.6:1 or more (WCAG AA) throughout.
                op = 0.15 + 0.65 * n / top
                body.append(f'<rect x="{x0 + j * cw + 1}" y="{yy + 1}" width="{cw - 2}" height="{row_h - 2}" '
                            f'fill="#0072B2" fill-opacity="{op:.2f}"><title>{ab}, 1 January {y}: {n}</title></rect>')
                body.append(f'<text x="{x0 + j * cw + cw / 2}" y="{yy + 15}" text-anchor="middle" font-size="11" '
                            f'fill="{INK}">{n}</text>')
    total = {y: sum(1 for r in rows if true_on(r, f"{y}-01-01")) for y in years}
    yy = 112 + len(shown) * row_h + 4
    body.append(f'<text x="{x0 - 10}" y="{yy + 15}" text-anchor="end" font-size="13" font-weight="600" fill="{INK}">all</text>')
    for j, y in enumerate(years):
        body.append(f'<text x="{x0 + j * cw + cw / 2}" y="{yy + 15}" text-anchor="middle" font-size="11" '
                    f'font-weight="600" fill="{INK}">{total[y]}</text>')
    take = (f"Of today's {len(rows)} findings, {total[2010]} were true in 2010 and {total[2020]} in 2020; "
            f"{len(rows) - total[2027]} are closed by 2027.")
    write("findings-years", svg(x0 + len(years) * cw + 30, yy + 44, "".join(body),
                                "Findings true of the law on 1 January of each year", take))


def coverage_chart(acts):
    norms = json.loads((ROOT / "docs" / "data" / "norms.json").read_text())["acts"]
    x0, bw, row_h = 120, 600, 26
    body = []
    best = None
    for i, ab in enumerate(acts):
        a = norms[ab]
        total, done = a["subdivisions"], sum(1 for n in a["norms"] if n["models"])
        share = done / total if total else 0
        best = max(best or (0, ""), (share, ab))
        y = 96 + i * row_h
        body.append(f'<text x="{x0 - 10}" y="{y + 16}" text-anchor="end" font-size="13" fill="{INK}">{esc(ab)}</text>')
        body.append(f'<rect x="{x0}" y="{y + 4}" width="{bw}" height="16" fill="{LINE}"/>')
        body.append(f'<rect x="{x0}" y="{y + 4}" width="{bw * share:.1f}" height="16" fill="#0072B2"/>')
        body.append(f'<text x="{x0 + bw + 8}" y="{y + 16}" font-size="12" fill="{MUTE}">{done} of {total} ({100 * share:.1f} %)</text>')
    all_done = sum(sum(1 for n in norms[a]["norms"] if n["models"]) for a in acts)
    all_total = sum(norms[a]["subdivisions"] for a in acts)
    take = (f"{all_done} of {all_total} subdivisions in force ({100 * all_done / all_total:.1f} %) are read by a formal model; "
            f"the highest share is in the {best[1]} ({100 * best[0]:.1f} %).")
    write("coverage", svg(x0 + bw + 160, 96 + len(acts) * row_h + 20, "".join(body),
                          "Subdivisions in force read by a formal model", take))


def main():
    acts = [a["abbrev"] for a in json.loads((ROOT / "tools" / "acts.json").read_text())]
    findings_chart(acts)
    years_chart(acts)
    coverage_chart(acts)
    print("charts: docs/media/findings.{svg,png}, docs/media/findings-years.{svg,png}, docs/media/coverage.{svg,png}")


if __name__ == "__main__":
    main()
