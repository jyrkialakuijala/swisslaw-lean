#!/usr/bin/env python3
"""The generated texts of sources/ against a second rendering: Fedlex's own HTML (ROADMAP 189).

tools/totext.py renders each act from the Akoma Ntoso XML. Fedlex publishes the same
version as HTML too, made by its own pipeline. This tool reads that HTML and compares, act
by act:

* every article, as a sequence of words (footnote markers and footnotes dropped, spaces
  normalized): the same, or the first place where the two differ;
* every heading (of a part, title, chapter, section, the final and transitional provisions
  of an amendment): present in the text as a line of its own.

  python3 -I tools/second_rendering.py --fetch   download the HTML (.cache/fedlex/html/)
  python3 -I tools/second_rendering.py           compare → results/second-rendering.csv

Annexes are not compared (the HTML lays out their tables differently). Exit status 1 on any
difference not recorded in data/second-rendering-reviewed.json.
"""
import csv, difflib, json, pathlib, re, sys, urllib.parse, urllib.request
from html.parser import HTMLParser

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache" / "fedlex" / "html"
OUT = ROOT / "results" / "second-rendering.csv"
REVIEWED = ROOT / "data" / "second-rendering-reviewed.json"
SPARQL = "https://fedlex.data.admin.ch/sparqlendpoint"
QUERY = """PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?url WHERE {{ <{eli}/{d}> jolux:isRealizedBy ?e .
  ?e jolux:language <http://publications.europa.eu/resource/authority/language/DEU> ;
     jolux:isEmbodiedBy ?m . ?m jolux:isExemplifiedBy ?url . FILTER(STRENDS(STR(?url), ".html")) }}"""
VOID = {"br", "img", "hr", "meta", "link", "input", "wbr"}
BLOCK = {"p", "dt", "dd", "h1", "h2", "h3", "h4", "h5", "h6", "div", "td", "th", "li"}


class Articles(HTMLParser):
    """{article id: text} and [heading text] of a Fedlex HTML page. The stack holds (tag,
    skipped): a footnote block («div.footnotes») and a footnote marker (a link to «#fn…») are
    skipped with everything inside them."""

    def __init__(self):
        super().__init__()
        self.arts, self.heads, self.stack, self.cur, self.buf, self.head = {}, [], [], None, [], None

    def handle_starttag(self, tag, a):
        a = dict(a)
        if tag in VOID:
            self.out(" ")
            return
        skip = (self.stack[-1][1] if self.stack else False) or \
            (tag == "div" and "footnotes" in (a.get("class") or "")) or \
            (tag == "a" and (a.get("href") or "").startswith("#fn"))
        self.stack.append((tag, skip))
        if tag == "article" and (a.get("id") or "").startswith("art_") and self.cur is None:
            self.cur, self.buf, self.depth = a["id"], [], len(self.stack)
        # Headings of the body only: not the act's title (preface, preamble) nor the annexes.
        if (a.get("id") or "") in ("preface", "preamble", "annex"):
            self.stack[-1] = (tag, True)
        if re.fullmatch(r"h[1-5]", tag) and self.cur is None and not skip:
            self.head = []
        if tag in BLOCK:
            self.out(" ")

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        while self.stack:
            t, _ = self.stack.pop()
            if t == tag:
                break
        if re.fullmatch(r"h[1-5]", tag) and self.head is not None:
            h = " ".join(words("".join(self.head)))
            if h:
                self.heads.append(h)
            self.head = None
        if tag == "article" and self.cur is not None and len(self.stack) < self.depth:
            self.arts[self.cur] = "".join(self.buf)
            self.cur = None

    def handle_data(self, d):
        if self.stack and self.stack[-1][1]:
            return
        self.out(d)

    def out(self, d):
        if self.cur is not None:
            self.buf.append(d)
        if self.head is not None:
            self.head.append(d)


def words(t):
    t = t.replace(" ", " ").replace(" ", " ").replace(" ", " ").replace("­", "")
    return re.findall(r"\S+", t)


def html_key(aid):
    """art_42_b → 42b, art_37_g_bis → 37gbis; a range (art_19_22, art_148_k_148_m) → None."""
    parts = aid.split("_")[1:]
    if sum(p.isdigit() for p in parts) > 1:          # art_19_22, art_148_k_148_m: repealed ranges
        return None
    return "".join(parts)


def text_articles(path):
    """{number: text} of the articles of a generated text: from «Art. N» to the next blank line."""
    out, cur = {}, None
    for line in path.read_text(encoding="utf-8").split("\n"):
        m = re.match(r"Art\.? (\d+[a-z]*)(?=\s|$)", line)     # «Art 131b ERV»: the XML lacks the stop
        if m and (cur is None or not line[len(m.group(0)):].strip()[:1].isdigit()):
            if m.group(1) not in out:
                cur = m.group(1)
                out[cur] = [line]
                continue
        if cur is not None:
            if not line.strip():
                cur = None
            else:
                out[cur].append(line)
    return {k: " ".join(v) for k, v in out.items()}


def fetch():
    CACHE.mkdir(parents=True, exist_ok=True)
    for m in json.loads((ROOT / "sources" / "manifest.json").read_text()):
        p = CACHE / f"{m['abbrev']}@{m['version']}.html"
        if p.exists():
            continue
        q = QUERY.format(eli=m["eli"], d=m["version"].replace("-", ""))
        req = urllib.request.Request(SPARQL + "?" + urllib.parse.urlencode({"query": q}),
                                     headers={"Accept": "text/csv"})
        with urllib.request.urlopen(req, timeout=300) as r:
            urls = [l.strip('"') for l in r.read().decode().splitlines()[1:] if l.strip()]
        if not urls:
            print(f"second_rendering: {m['abbrev']}: Fedlex lists no HTML for {m['version']}", flush=True)
            continue
        with urllib.request.urlopen(sorted(urls)[0], timeout=300) as r:
            p.write_bytes(r.read())
        print(f"second_rendering: {m['abbrev']} fetched", flush=True)


def compare(m):
    """[(act, kind, where, detail)] of the differences of one act; (articles, same, headings)."""
    p = CACHE / f"{m['abbrev']}@{m['version']}.html"
    parser = Articles()
    parser.feed(p.read_text(encoding="utf-8"))
    text_path = ROOT / "sources" / m["file"]
    txt = text_articles(text_path)
    lines = {" ".join(words(l)) for l in text_path.read_text(encoding="utf-8").split("\n")}
    rows, same, n = [], 0, 0
    for aid, body in parser.arts.items():
        k = html_key(aid)
        if k is None:
            continue
        n += 1
        a, b = words(body), [w for w in words(txt.get(k, "")) if w != "|"]   # «|» separates table cells
        if not b:
            rows.append((m["abbrev"], "article", k, "not in the generated text"))
        elif a == b:
            same += 1
        else:
            sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
            op = next(o for o in sm.get_opcodes() if o[0] != "equal")
            ctx = " ".join(a[max(0, op[1] - 4):op[1]])
            rows.append((m["abbrev"], "article", k, f"after «{ctx}»: HTML «{' '.join(a[op[1]:op[2]])[:80]}», "
                                                     f"text «{' '.join(b[op[3]:op[4]])[:80]}»"))
    heads = [h for h in parser.heads if not h.startswith("Art. ")]
    for h in heads:
        if h not in lines and not any(l.startswith(h) for l in lines):
            rows.append((m["abbrev"], "heading", h[:60], "heading not a line of the generated text"))
    return rows, (n, same, len(heads))


def main():
    if "--fetch" in sys.argv:
        fetch()
    reviewed = json.loads(REVIEWED.read_text(encoding="utf-8")) if REVIEWED.exists() else {}
    rows, total, open_ = [], [0, 0, 0], []
    for m in json.loads((ROOT / "sources" / "manifest.json").read_text()):
        if not (CACHE / f"{m['abbrev']}@{m['version']}.html").exists():
            print(f"second_rendering: {m['abbrev']}: no HTML in the cache (--fetch)")
            continue
        r, (n, same, h) = compare(m)
        rows += r
        total = [total[0] + n, total[1] + same, total[2] + h]
        open_ += [x for x in r if f"{x[0]} {x[1]} {x[2]}" not in reviewed]
    with open(OUT, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["act", "kind", "where", "detail"])
        w.writerows(rows)
    for x in open_[:40]:
        print(f"  {x[0]} {x[1]} {x[2]}: {x[3]}")
    print(f"second_rendering: {total[1]} of {total[0]} articles word for word as in Fedlex's HTML; "
          f"{total[2] - sum(x[1] == 'heading' for x in rows)} of {total[2]} headings found"
          + (f"; {len(open_)} differences not reviewed" if open_ else ""))
    sys.exit(1 if open_ else 0)


if __name__ == "__main__":
    main()
