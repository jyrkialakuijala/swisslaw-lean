"""Precision and recall of the document checker on a labelled set of invented documents.

The documents in data/document-labelled/ were written, and each citation labelled, by an agent
that read only the statute texts in sources/ and sources/upcoming/, never the checker or its
example. Each labelled citation is one of: ok, failsNow, failsAhead (with the date),
rewordedAhead (with the date), notYetInForce, noAct. The checker's findings map onto these
(failsThen → failsAhead, rewordedThen → rewordedAhead, none → noAct).

  python3 -I tools/doc_score.py            the scores, written to results/doc-score.csv
  python3 -I tools/doc_score.py --labels DIR

«Needs a look» is every label but ok: precision is the share of the checker's flags that the
labels flag too, recall the share of labelled problems the checker flags. The exact label (and
date) is counted separately, with a confusion table.
"""
import argparse, csv, pathlib, re, sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import check_document as cd  # noqa: E402

LABELS = ROOT / "data" / "document-labelled"
MAP = {"ok": "ok", "failsNow": "failsNow", "failsThen": "failsAhead", "rewordedThen": "rewordedAhead",
       "notYetInForce": "notYetInForce", "none": "noAct"}
ORDER = ["ok", "failsNow", "failsAhead", "rewordedAhead", "notYetInForce", "noAct", "(missed)", "(other)"]


def tool_label(r):
    lab = MAP.get(r[6], "(other)")
    m = cd.STEP_DATE.search(r[7]) or re.search(r"(\d{4}-\d{2}-\d{2})", r[7])
    date = m.group(1) if lab in ("failsAhead", "rewordedAhead", "notYetInForce") and m else ""
    return lab, date


def score(label_dir):
    labels = list(csv.DictReader(open(label_dir / "labels.csv", newline="", encoding="utf-8")))
    docs = sorted({label_dir / l["document"] for l in labels})
    rows, _, _ = cd.check(docs)
    # «Z. n» counts the document's paragraphs, not its lines: a labelled citation is matched to the
    # checker's first unused row of the same document and article whose text it contains, in order.
    # A citation may yield more than one row (a quotation, the document's date): the first is the verdict.
    used, out, conf = set(), [], Counter()
    for l in sorted(labels, key=lambda l: (l["document"], int(l["line"]))):
        for art in (l["article"].split(";") if l["label"] != "noAct" else [""]):
            have = ("(missed)", "")
            for i, r in enumerate(rows):
                if i in used or r[0] != l["document"] or r[2] not in l["citation"]:
                    continue
                if (r[6] == "none") if l["label"] == "noAct" else (r[4] == art and r[6] != "none"):
                    used.add(i)
                    used.update(j for j in range(i + 1, len(rows)) if rows[j][:6] == r[:6])
                    have = tool_label(r)
                    break
            want = (l["label"], l["date"])
            conf[(want[0], have[0])] += 1
            out.append([l["document"], l["line"], l["citation"], art, want[0], want[1], have[0], have[1],
                        "yes" if want == have else "no"])
    flag_l = [o[4] not in ("ok",) for o in out]
    flag_t = [o[6] not in ("ok", "(missed)") for o in out]
    precision, recall, tp = rates(flag_l, flag_t)
    exact = sum(o[8] == "yes" for o in out) / max(1, len(out))
    return out, conf, precision, recall, exact, (tp, sum(flag_t), sum(flag_l))


def rates(flag_l, flag_t):
    """(precision, recall, true positives) of the checker's flags against the labels' flags."""
    tp = sum(a and b for a, b in zip(flag_l, flag_t))
    return tp / max(1, sum(flag_t)), tp / max(1, sum(flag_l)), tp


def selftest():
    # Labels flag 1 and 3, the checker 1 and 2: one of two flags right, one of two problems found.
    assert rates([True, False, True, False], [True, True, False, False]) == (0.5, 0.5, 1)
    assert rates([False, False], [False, False]) == (0.0, 0.0, 0)
    assert rates([True, True, True, False], [True, False, False, False]) == (1.0, 1 / 3, 1)
    print("doc_score: selftest passed")


def main():
    if "--selftest" in sys.argv:
        return selftest()
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--labels", type=pathlib.Path, default=LABELS)
    ap.add_argument("--csv", type=pathlib.Path, default=ROOT / "results" / "doc-score.csv")
    args = ap.parse_args()
    out, conf, p, r, exact, (tp, nt, nl) = score(args.labels)
    with open(args.csv, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["document", "line", "citation", "article", "label", "labelDate", "checker", "checkerDate", "agree"])
        w.writerows(out)
    print(f"doc_score: {len(out)} labelled citations; needs a look: precision {p:.2f} ({tp} of {nt} flags), "
          f"recall {r:.2f} ({tp} of {nl} labelled problems); exact label and date {exact:.2f}")
    print("  label \\ checker  " + " ".join(f"{c[:9]:>9}" for c in ORDER))
    for a in ORDER[:6]:
        print(f"  {a:<16} " + " ".join(f"{conf[(a, b)] or '':>9}" for b in ORDER))
    for o in out:
        if o[8] == "no":
            print(f"  differs: {o[0]} Z. {o[1]} {o[2]}: label {o[4]} {o[5]}, checker {o[6]} {o[7]}".rstrip())


if __name__ == "__main__":
    main()
