#!/usr/bin/env python3
"""Every in-force theorem names the step whose text the module formalizes.

  python3 -I tools/check_steps.py [--verbose]
  python3 -I tools/check_steps.py --selftest   # a module naming the wrong step is reported

A hand-written module proves the provisions it formalizes in force with
`Gen.<Act>.act.allInForce [...] = true` (the law in force) or `Gen.Upcoming<year>.<Act>…`
(the law of the step of tools/upcoming.json of that year). Its
quotations («…») show which text it formalizes. For each act a module quotes and proves
provisions of, each quotation must be found in the text of a step its theorems name for
that act: a module that quotes the wording of 2027 but proves only `Gen.ERV.act…` names
the wrong step, and so does one that proves only `Gen.Upcoming2027.ERV.act…` but quotes a
wording that 2027 no longer has. A step that leaves an act unchanged has the text of the
step before.

And a module that quotes a wording a later step changes must formalize that step for
the act as well (an `allInForce` theorem on its structure): until it does, the check
fails, so a change of the law ahead cannot leave a module quoting a text about to go.

A quotation is attributed to an act as in tools/check_quotes.py (the act named nearest
before it, else the module's folder). Exit status 1 if a quotation is found only in the
texts of steps the module does not name.
"""
import json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import check_quotes as cq  # noqa: E402
import generate as g  # noqa: E402
import steps as sp  # noqa: E402

ROOT = cq.ROOT
LIST = re.compile(r"Gen\.(?:(Upcoming\d*)\.)?(\w+)\.act\.allInForce\s*\[([^\]]*)\]\s*=\s*true", re.S)


def step_texts(src, acts, up):
    """act → [(step name, text)]: the law in force, then each step (unchanged acts carry on)."""
    out = {}
    for a in acts:
        ab = a["abbrev"]
        if ab not in src:
            continue
        cur, seq = src[ab], [(None, src[ab])]
        for k, s in enumerate(up["steps"]):
            ns = sp.namespace(s)
            key = f"{ab}@{s['versions'][ab]}" if ab in s["versions"] else None
            if key and key in src:
                cur = src[key]
            seq.append((ns, cur))
        out[ab] = seq
    return out


def check(verbose=False, override=None):
    """(bad, checked, modules); `override` maps a module path to a text to check instead."""
    override = override or {}
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    up = json.loads((ROOT / "tools" / "upcoming.json").read_text())
    src = cq.sources()
    steps = step_texts(src, acts, up)
    ident = {g.lean_ident(a["abbrev"]): a["abbrev"] for a in acts}
    abbrevs = sorted((a["abbrev"] for a in acts), key=len, reverse=True)
    act_re = re.compile(r"\b(" + "|".join(map(re.escape, abbrevs)) + r")\b")
    bad, stale, checked, modules = [], [], 0, 0
    for p in sorted((ROOT / "SwissLaw").rglob("*.lean")):
        if "Gen" in p.parts:
            continue
        text = override.get(p, None) or p.read_text(encoding="utf-8")
        named = {}
        for m in LIST.finditer(text):
            ab = ident.get(m.group(2))
            if ab:
                named.setdefault(ab, set()).add(m.group(1))
        if not named:
            continue
        modules += 1
        default = next((part for part in reversed(p.parts) if part in steps), None)
        for start, raw in cq.quotes(text):
            q = cq.norm(raw.replace("\n--", " ").replace("‹", "«").replace("›", "»"))
            q = re.sub(r"\s*\n\s*", " ", q)
            if len(q.split()) <= 2 or not re.search(r"[a-zäöü]", q):
                continue
            near = act_re.findall(text[max(0, start - 400):start])
            ab = near[-1] if near else default
            if ab not in named or ab not in steps:
                continue
            found = [ns for ns, t in steps[ab] if cq.found_in(q, t)]
            if not found:
                continue          # tools/check_quotes.py reports it, or it quotes another act
            checked += 1
            # A quotation of a step's text that a later step no longer has: the module must
            # formalize that later step too (it has been updated), or it formalizes a text that
            # is about to change without saying how.
            for k, (ns, t) in enumerate(steps[ab]):
                if k and ns not in found and steps[ab][k - 1][0] in found and ns not in named[ab] \
                        and set(found) & named[ab]:
                    line = text[:start].count("\n") + 1
                    stale.append(f"{p.relative_to(ROOT)}:{line}: «{q[:80]}{'…' if len(q) > 80 else ''}» is not "
                                 f"in the {ab} text of {ns}; the module does not formalize {ns} for {ab}")
            if not set(found) & named[ab]:
                line = text[:start].count("\n") + 1
                label = lambda ns: "in force" if ns is None else ns
                bad.append(f"{p.relative_to(ROOT)}:{line}: «{q[:80]}{'…' if len(q) > 80 else ''}» is the "
                           f"{ab} text of {', '.join(map(label, found))}; the module proves "
                           f"{', '.join(sorted(map(label, named[ab])))}")
            elif verbose:
                print("ok", p.relative_to(ROOT), ab, q[:50])
    return bad + stale, checked, modules


# The two modules of the self-test formalize the first step of tools/upcoming.json; when that
# step enters into force (tools/rollover.py) the self-test needs modules of the next one.
SELFTEST = ("SwissLaw/BankG/DepositProtection.lean", "SwissLaw/LiqV/Nsfr.lean", "LiqV")


def main():
    if "--selftest" in sys.argv:
        path, second, act = SELFTEST
        ns = sp.namespace(sp.load()[0])
        p = ROOT / path
        bad, _, _ = check(override={p: re.sub(rf"Gen\.{ns}\.(\w+)\.act\.allInForce", r"Gen.\1.act.allInForce",
                                              p.read_text(encoding="utf-8"))})
        ok1 = bool(bad)
        print(f"{'ok  ' if ok1 else 'FAIL'} a module proving the law in force but quoting the text of {ns} is reported")
        # A module quoting a wording that changes in 2027, without its 2027 theorem.
        p = ROOT / second
        t = p.read_text(encoding="utf-8")
        t = re.sub(rf"SwissLaw\.Gen\.{ns}\.{act}\.act\.allInForce\s*\[[^\]]*\]\s*=\s*true", "True", t)
        bad, _, _ = check(override={p: t})
        ok2 = any(f"does not formalize {ns}" in x for x in bad)
        print(f"{'ok  ' if ok2 else 'FAIL'} a module quoting a wording that changes in {ns} without formalizing it is reported")
        sys.exit(0 if ok1 and ok2 else 1)
    bad, checked, modules = check("--verbose" in sys.argv)
    for b in bad:
        print(b)
    print(f"check_steps: {checked - len(bad)} of {checked} quotations in {modules} modules are of a step "
          f"their theorems name")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
