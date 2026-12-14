#!/usr/bin/env python3
"""Recall benchmark: the confirmed defects the pipeline must report, and the
readings it must not produce (data/benchmark/cases.json, HazardAnalysis.md).

  python3 -I tools/check_benchmark.py

Reads the record of findings (docs/data/findings.json), so it runs without the
Fedlex cache, in CI. A 'report' case passes if some finding of its act has its
site (or a site below it) and a summary containing every string of
'contains'. A 'silent' case passes if no such finding exists. Exit status 1 if
any case fails.
"""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def matches(case, f):
    return (f["act"] == case["act"]
            and (f["site"] == case["site"] or f["site"].startswith(case["site"] + "/"))
            and all(s in f["summary"] for s in case["contains"]))


def selftest():
    """The matching rule on invented findings: a subdivision counts for its article, a longer
    number does not, and every string of 'contains' must be in the summary."""
    case = {"act": "BankG", "site": "5", "contains": ["Lücke", "Abs."]}
    f = lambda site, summary="Eine Lücke in Abs. 2": {"act": "BankG", "site": site, "summary": summary}
    assert matches(case, f("5")) and matches(case, f("5/2")) and matches(case, f("5/2/a"))
    assert not matches(case, f("50/1")) and not matches(case, f("5", "Eine Lücke"))
    assert not matches(case, dict(f("5"), act="BankV"))


def main():
    selftest()
    cases = json.loads((ROOT / "data" / "benchmark" / "cases.json").read_text())["cases"]
    findings = json.loads((ROOT / "docs" / "data" / "findings.json").read_text())
    failed = []
    for c in cases:
        hit = any(matches(c, f) for f in findings)
        if hit != (c["expect"] == "report"):
            failed.append(f"{c['id']}: expected {'a finding' if c['expect'] == 'report' else 'no finding'} "
                          f"at {c['act']} {c['site']} ({c['source']})")
    for m in failed:
        print(m)
    rep = sum(c["expect"] == "report" for c in cases)
    print(f"check_benchmark: {len(cases) - len(failed)} of {len(cases)} cases hold "
          f"({rep} to report, {len(cases) - rep} to stay silent on)")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
