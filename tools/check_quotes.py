#!/usr/bin/env python3
"""Quote fidelity: every «…» quotation in the hand-written Lean files must be
found word for word in the source text of an act.

  python3 -I tools/check_quotes.py [--verbose]

A quotation may be abridged with « … » (or «...»): each piece between the
ellipses must occur, in order, in the same act. Line breaks and spaces are
normalized, soft hyphens and the narrow no-break space are ignored. A
quotation is looked for first in the act named nearest before it («Art. 5 Abs. 2
FIDLEG») and then in every act, including the versions ahead in
sources/upcoming/: the check is that the words stand in a source, not that they
stand in the act named. (The nearest name is often another act: about one
quotation in eight of those with a name before them is found only elsewhere.)

Quotation marks inside quotations are German ‹…› and are kept. Short phrases
of one or two words are not checked (they are terms, not quotations).

French and Italian wording is quoted in straight double quotes ("égal ou
inférieur"). Each such quotation of three words or more in a comment, that is
not German and reads as French or Italian (a function word of those languages),
is looked for in the French and Italian texts of every act, in force and ahead,
annexes included (the XML of the Fedlex cache read as text). Without the cache
(CI) that part is skipped and says so.
Exit status 1 if any quotation is not found.
"""
import html, json, pathlib, re, sys, unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent
ELLIPSIS = re.compile(r"\s*(?:…|\.\.\.)\s*")


def norm(s):
    s = unicodedata.normalize("NFC", s).replace("­", "").replace(" ", " ").replace(" ", " ")
    s = s.replace("‑", "-").replace("–", "–")
    return re.sub(r"\s+", " ", s).strip()


def sources():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    out = {}
    for a in acts:
        files = sorted((ROOT / "sources").glob(f"SR-{a['sr']}-{a['abbrev']}-de-*.txt"))
        if files:
            out[a["abbrev"]] = norm(files[-1].read_text(encoding="utf-8"))
    # The versions ahead (tools/upcoming.py), for the modules that formalize them.
    up = ROOT / "sources" / "upcoming" / "manifest.json"
    if up.exists():
        for e in json.loads(up.read_text()):
            out[f"{e['abbrev']}@{e['version']}"] = norm((up.parent / e["file"]).read_text(encoding="utf-8"))
    return out


CACHE = ROOT / ".cache" / "fedlex"
COMMENT = re.compile(r"/-.*?-/|--[^\n]*", re.S)
STRAIGHT = re.compile(r'"([^"\n]{3,}?)"|“([^”]{3,}?)”')
FR_IT = re.compile(r"(?<![\wÀ-ÿ])(?:le|la|les|des|du|de|à|au|aux|est|sont|et|ou|une|un|il|lo|gli|della|delle|"
                   r"del|dei|che|è|sono|nel|nella|una|o|e)(?![\wÀ-ÿ])", re.I)


def fr_it_sources():
    """{file stem: text} of the French and Italian XML of the cache, tags dropped; None without it."""
    if not CACHE.is_dir():
        return None
    out = {}
    for p in sorted(CACHE.glob("*.FRA*.xml")) + sorted(CACHE.glob("*.ITA*.xml")):
        out[p.stem] = norm(html.unescape(re.sub(r"<[^>]+>", " ", p.read_text(encoding="utf-8"))))
    return out


def straight_quotes(text):
    """(offset, quotation) of the straight-quoted phrases in the comments of a Lean file."""
    for c in COMMENT.finditer(text):
        body = c.group(0).replace("\n--", " ")
        for m in STRAIGHT.finditer(body):
            yield c.start() + m.start(), m.group(1) or m.group(2)


def quotes(text):
    """Quotations in doc comments and comments: «…», nesting allowed."""
    out, depth, start = [], 0, 0
    for i, ch in enumerate(text):
        if ch == "«":
            if depth == 0:
                start = i + 1
            depth += 1
        elif ch == "»" and depth:
            depth -= 1
            if depth == 0:
                out.append((start, text[start:i]))
    return out


def found_in(q, text):
    """In order, each piece; the first letter may differ in case (a quotation
    that starts in the middle of a sentence, or at its start)."""
    if q and not _found(q, text):
        return _found(q[0].swapcase() + q[1:], text)
    return True


def _found(q, text):
    pos = 0
    for piece in filter(None, ELLIPSIS.split(q)):
        piece = piece.strip(" ,;:")
        if not piece:
            continue
        k = text.find(piece, pos)
        if k < 0:
            return False
        pos = k + len(piece)
    return True


def main():
    verbose = "--verbose" in sys.argv
    src = sources()
    abbrevs = sorted(src, key=len, reverse=True)
    act_re = re.compile(r"\b(" + "|".join(map(re.escape, abbrevs)) + r")\b")
    files = [p for p in sorted((ROOT / "SwissLaw").rglob("*.lean")) if "Gen" not in p.parts]
    checked, missing = 0, []
    for p in files:
        text = p.read_text(encoding="utf-8")
        default = None
        for part in p.parts:   # SwissLaw/ERV/Capital.lean → ERV
            if part in src:
                default = part
        for start, raw in quotes(text):
            q = norm(raw.replace("\n--", " ").replace("‹", "«").replace("›", "»"))
            q = re.sub(r"\s*\n\s*", " ", q)
            if len(q.split()) <= 2 or not re.search(r"[a-zäöü]", q):
                continue
            checked += 1
            # The act named nearest before the quotation, within the same comment.
            window = text[max(0, start - 400):start]
            named = act_re.findall(window)
            cands = ([named[-1]] if named else []) + ([default] if default else []) + list(src)
            if not any(found_in(q, src[c]) for c in dict.fromkeys(cands)):
                line = text[:start].count("\n") + 1
                missing.append(f"{p.relative_to(ROOT)}:{line}: «{q[:120]}{'…' if len(q) > 120 else ''}»: in no source"
                               + (f" (nearest act named: {named[-1]})" if named else ""))
            elif verbose:
                print("ok", p.relative_to(ROOT), q[:60])
    for m in missing:
        print(m)
    print(f"check_quotes: {checked - len(missing)} of {checked} quotations found in the source texts")
    other = fr_it_sources()
    if other is None:
        print("check_quotes: French and Italian quotations not checked (no Fedlex cache)")
    else:
        german = list(src.values())
        n, lost = 0, []
        for p in files:
            text = p.read_text(encoding="utf-8")
            for off, raw in straight_quotes(text):
                q = norm(re.sub(r"\s*\n\s*", " ", raw))
                if len(q.split()) <= 2 or not FR_IT.search(q) or any(found_in(q, s) for s in german):
                    continue
                n += 1
                if not any(found_in(q, s) for s in other.values()):
                    lost.append(f"{p.relative_to(ROOT)}:{text[:off].count(chr(10)) + 1}: \"{q[:120]}\": "
                                "in no French or Italian text")
        for m in lost:
            print(m)
        print(f"check_quotes: {n - len(lost)} of {n} French and Italian quotations found in those texts")
        missing += lost
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
