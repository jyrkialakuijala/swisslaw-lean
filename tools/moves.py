#!/usr/bin/env python3
"""Provisions that moved: renumbered within an act, or carried over into a successor act.

  python3 -I tools/moves.py              the concordance of the replaced acts the project cites
  python3 -I tools/moves.py --selftest   check the matcher on a renumbered and a split article

A Swiss amendment rarely renumbers: an inserted article takes a letter («28a»), a repealed one
stays as «Aufgehoben». Since 2020 no article of the project's acts has moved between two
consolidations (tools/compare.py checks every step with `article_moves`). Provisions move when
an act is replaced: the Bankenverordnung of 30 April 2014 took over most of that of 17 May 1972,
which ABV-FINMA still cites («Artikel 5 Absatz 2 der BankV» of 1972).

The matcher compares paragraphs, not whole articles, since a replacing act splits and merges
them (BankV 1972 Art. 7 became Art. 9 and 10). Each paragraph of the old text goes to the most
similar paragraph of the new one (difflib ratio on lower-cased words, at least `THRESHOLD`, 0.7: below it, pairs share boilerplate rather than content),
one old paragraph to one new. SwissLaw/Gen/Moves.lean holds the concordance and proves every
old paragraph a subdivision of the old structure (SwissLaw/Gen/Historical/) and every new one
in force in the act now. Writes results/moves.csv.
"""
import csv, difflib, json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "Moves.lean"
THRESHOLD = 0.7   # below it pairs share boilerplate («… sinngemäss») more than content
# A replaced act and the act that replaced it: (historical text, its module, successor).
SUCCESSORS = [("BankV-1972", "2013-01-01", "BankV")]


def norm(t):
    return re.sub(r"\s+", " ", re.sub(r"[^\wäöüÄÖÜß ]", " ", t.lower())).strip()


def units(arts):
    """(article, paragraph, words) for each paragraph in force (the article itself when it
    has none); letters and items belong to their paragraph."""
    out = []
    for a in arts:
        if a.status != "inForce":
            continue
        paras = {}
        for p, w, _ in a.texts:
            paras.setdefault(p.split("/")[0], []).append(w)
        for p, ws in paras.items():
            out.append((a.id, p, norm(" ".join(ws))))
    return out


def ratio(x, y):
    sm = difflib.SequenceMatcher(None, x, y, autojunk=False)
    if sm.real_quick_ratio() < THRESHOLD or sm.quick_ratio() < THRESHOLD:
        return 0.0
    return sm.ratio()


def concordance(old, new, minlen=40):
    """[(old art, old para, new art, new para, ratio)]: each old paragraph to its closest new
    paragraph, one to one, best pairs first."""
    a = [u for u in units(old) if len(u[2]) >= minlen]
    b = units(new)
    cand = sorted(((ratio(x[2], y[2]), i, j) for i, x in enumerate(a) for j, y in enumerate(b)), reverse=True)
    used_a, used_b, out = set(), set(), []
    for r, i, j in cand:
        if r < THRESHOLD:
            break
        if i in used_a or j in used_b:
            continue
        used_a.add(i)
        used_b.add(j)
        out.append((a[i][0], a[i][1], b[j][0], b[j][1], round(r, 3)))
    key = lambda t: (int(re.match(r"\d*", t[0]).group() or 0), t[0], t[1])
    return sorted(out, key=key)


def article_moves(a, b, threshold=0.8):
    """Between two versions of one act (dicts id → Article): the articles that vanish
    (removed or repealed) whose words reappear under a new number. {new id: old id}."""
    gone = [x for k, x in a.items() if x.status == "inForce" and (k not in b or b[k].status != "inForce")]
    new = [y for k, y in b.items() if y.status == "inForce" and (k not in a or a[k].status != "inForce")]
    text = lambda x: norm(" ".join(w for _, w, _ in x.texts))
    cand = sorted(((ratio(text(x), text(y)), x.id, y.id) for x in gone for y in new), reverse=True)
    out, used = {}, set()
    for r, i, j in cand:
        if r >= threshold and i not in used and j not in out:
            used.add(i)
            out[j] = i
    return out


def selftest():
    def art(i, paras):
        a = g.Article(i)
        a.texts = [(p, w, "") for p, w in paras]
        a.subs = [(p, "inForce") for p, _ in paras if p]
        return a
    w1 = "Die Bank muss ihren Geschäftsbereich in den Statuten sachlich und geografisch genau umschreiben."
    w2 = "Die Bank muss tatsächlich von der Schweiz aus geleitet werden."
    w3 = "Die Prüfgesellschaft erstattet der FINMA jährlich einen Bericht über die Prüfung."
    old = {"7": art("7", [("1", w1), ("2", w2)]), "8": art("8", [("", w3)])}
    rep = art("8", [("", "Aufgehoben")])
    rep.status = "repealed"
    new = {"7": art("7", [("1", w1), ("2", w2)]), "8": rep, "8a": art("8a", [("", w3 + " Sie stellt ihn zu.")])}
    assert article_moves(old, new) == {"8a": "8"}, article_moves(old, new)
    split = [art("9", [("", w1)]), art("10", [("", w2)])]
    assert concordance(list(old.values())[:1], split) == [("7", "1", "9", "", 1.0), ("7", "2", "10", "", 1.0)]
    assert article_moves(old, old) == {}
    # Shared boilerplate is not a move: «… gelten sinngemäss für …» about other institutions (similarity 0.64).
    b1 = "Die Bestimmungen über die Banken und ihre Prüfgesellschaften gelten sinngemäss für die Wertpapierhäuser."
    b2 = "Die Bestimmungen über die Banken gelten sinngemäss für die Finanzgruppen und Finanzkonglomerate."
    assert article_moves({"9": art("9", [("", b1)])}, {"9": rep, "9a": art("9a", [("", b2)])}) == {}
    assert concordance([art("9", [("", b1)])], [art("9", [("", b2)])]) == []
    print("moves: selftest passed")


def main():
    import pdf_structure as ps
    import fetch as f
    acts = {a["abbrev"]: a for a in json.loads((ROOT / "tools" / "acts.json").read_text())}
    rows, L = [], ["-- Generated by tools/moves.py. Do not edit by hand.", "import SwissLaw.Gen",
                   "import SwissLaw.Gen.Historical", "", "set_option maxRecDepth 100000", "", "/-!",
                   "# Provisions carried over from a replaced act", "",
                   "For each replaced act the project cites, each paragraph of its last version and the",
                   "paragraph of its successor that took it over (the closest wording, one to one). The",
                   "kernel checks that every old paragraph is a subdivision of the old structure and every",
                   "new one is in force now. -/", "", "namespace SwissLaw.Gen.Moves", "open SwissLaw.Fedlex", ""]
    for old_ab, version, new_ab in SUCCESSORS:
        xml = g.CACHE / f"{old_ab}@{version}.xml"
        old = g.parse_act(xml) if xml.exists() else ps.parse(g.CACHE / "pdf" / f"{old_ab}@{version}.pdf")
        new = g.parse_act(g.CACHE / f"{new_ab}.xml")
        pairs = concordance(old, new)
        units_old = [u for u in units(old) if len(u[2]) >= 40]
        rows += [{"old act": old_ab, "old version": version, "old article": oa, "old paragraph": op,
                  "new act": new_ab, "new article": na, "new paragraph": np_, "similarity": r}
                 for oa, op, na, np_, r in pairs]
        ident = g.lean_ident(old_ab)
        oldmod = f"SwissLaw.Gen.Historical.{ident}_{version.replace('-', '')}.{ident}.act"
        L.append(f"/-- {old_ab} ({version}) → {new_ab}: (old article, paragraph, new article, paragraph). -/")
        L.append(f"def {ident} : List (String × String × String × String) := [")
        L.append(",\n".join(f"  ({g.lstr(oa)}, {g.lstr(op)}, {g.lstr(na)}, {g.lstr(np_)})" for oa, op, na, np_, _ in pairs))
        L += ["]", "",
              f"/-- {len(pairs)} of the {len(units_old)} paragraphs of {old_ab} have a successor in {new_ab}. -/",
              f"theorem {ident}_sites :",
              f"    {oldmod}.allInForce ({ident}.map fun m => (m.1, m.2.1)) = true ∧",
              f"    SwissLaw.Gen.{g.lean_ident(new_ab)}.act.allInForce ({ident}.map fun m => (m.2.2.1, m.2.2.2)) = true := by",
              "  decide +kernel", ""]
        print(f"moves: {old_ab} ({version}) → {new_ab}: {len(pairs)} of {len(units_old)} paragraphs carried over")
    L += ["end SwissLaw.Gen.Moves", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    with open(ROOT / "results" / "moves.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, list(rows[0]))
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    selftest() if "--selftest" in sys.argv else main()
