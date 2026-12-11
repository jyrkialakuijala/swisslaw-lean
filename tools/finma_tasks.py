#!/usr/bin/env python3
"""FINMA's rule-making tasks and the FINMA ordinances that carry them out.

  python3 -I tools/finma_tasks.py

1. In every act and Federal Council ordinance of the project, the clauses that
   give FINMA a rule-making task or power: «Die FINMA regelt …», «erlässt …»,
   «bestimmt …», «legt … fest», «konkretisiert …», «kann … vorsehen»; and those
   by which the Federal Council «kann die FINMA ermächtigen». Case-by-case
   powers («im Einzelfall», «durch Verfügung», «in begründeten Fällen») are
   not rule-making and are left out. The detector is a pattern over the
   wording; every clause it lists is quoted so that a reader can judge it.

2. The FINMA ordinances (SR …-FINMA) name their legal bases in their ingress
   and in the basis lines of their articles («(Art. 12 Abs. 5 BankV)»); these
   come from tools/enrich.py (docs/data/links.json, delegations). A clause is
   carried out by an ordinance when the ordinance names the clause's article
   (or the clause itself) as a basis.

A clause no FINMA ordinance names is not an error: FINMA may use a power by
circular or not at all («kann»), and an ordinance may rest on a clause without
naming it. The map shows where the law gives FINMA rules to make and where its
ordinances say they rest.

Writes docs/data/finma.json and SwissLaw/Gen/FinmaTasks.lean.
"""
import json, pathlib, re, sys
from collections import defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402

ROOT = g.ROOT

CASE = re.compile(r"im Einzelfall|in (?:begründeten |besonderen )?Einzelfällen|durch Verfügung|eine Verfügung|in begründeten Fällen"
                  r"|in besonderen Fällen|auf Gesuch|auf Antrag|von Fall zu Fall|für den Einzelfall"
                  r"|in ihrem Entscheid|bei der Bewilligungserteilung|in der Bewilligung")
# FINMA as the subject of a rule-making verb, within one clause.
RULES = re.compile(
    r"\b[Dd]ie FINMA\s+(?:kann\s+)?(?:[^.;:]{0,80}?\s)?"
    r"(?:regelt|erlässt|bestimmt|legt\b[^.;:]{0,160}?\bfest|konkretisiert|präzisiert|umschreibt"
    r"|(?<=kann\s)[^.;:]{0,160}?\b(?:vorsehen|festlegen|regeln|näher regeln|erlassen|bestimmen|vorschreiben|präzisieren|konkretisieren))\b")
# The same with the verb first or in the passive: «Im Übrigen regelt die FINMA die Einzelheiten»,
# «Die FINMA ist ermächtigt, Vorschriften … zu erlassen», «… werden auf dem Verordnungsweg
# konkretisiert durch: a. die FINMA …», «Die FINMA führt die Bestimmungen … näher aus».
RULES_MORE = re.compile(
    r"\b(?:regelt|erlässt|bestimmt|konkretisiert|präzisiert)\s+die FINMA\b|\blegt die FINMA\b[^.;:]{0,160}?\bfest\b"
    r"|\b[Dd]ie FINMA ist ermächtigt\b[^.;:]{0,200}?\b(?:zu erlassen|zu regeln|festzulegen)"
    r"|auf dem Verordnungsweg konkretisiert durch\b[^.]{0,40}?\bdie FINMA"
    r"|\b[Dd]ie FINMA führt\b[^.;:]{0,160}?\bnäher aus\b")
AUTHORISABLE = re.compile(r"\b(?:kann|können)\s+(?:er|der Bundesrat|sie)?\s*(?:die FINMA|der FINMA)\s+(?:ermächtigen|übertragen)"
                          r"|ermächtigt die FINMA|überträgt (?:er )?der FINMA")


def kind_of(text):
    if AUTHORISABLE.search(text):
        return "authorisable"
    for s in sentences(text):
        if (RULES.search(s) or RULES_MORE.search(s)) and not CASE.search(s):
            return "rules"
    return None


def sentences(text):
    return [x for x in re.split(r"(?<=[.;])\s+(?=[A-ZÄÖÜa-z])", text) if x]


def matching_sentence(text):
    for s in sentences(text):
        if AUTHORISABLE.search(s) or ((RULES.search(s) or RULES_MORE.search(s)) and not CASE.search(s)):
            return s
    return text


# Acts on FINMA as an employer: the rules they ask FINMA to make are internal staff
# regulations (Reglemente), which no ordinance names as its basis.
EMPLOYER = {"FINMA-PersV"}


def circular_bases(skip=()):
    """Articles FINMA's circulars state as their legal basis: (act, article) → [circular]."""
    circ_path = ROOT / "docs" / "data" / "circulars.json"
    circ_bases = defaultdict(list)
    if circ_path.exists():
        for c in json.loads(circ_path.read_text())["circulars"]:
            if c["id"] in skip:
                continue
            for b in c["bases"]:
                for art, _ in b.get("targets", []):
                    if c["id"] not in circ_bases[(b["act"], art)]:
                        circ_bases[(b["act"], art)].append(c["id"])
    return circ_bases


def tasks(acts, parsed, delegations, circ_bases):
    """The clauses giving FINMA rules to make, with the ordinances and circulars naming
    them; and the bases of FINMA ordinances no clause covers."""
    finma_ords = [a["abbrev"] for a in acts if a["abbrev"].endswith("-FINMA")]
    # Bases named by the FINMA ordinances: (act, article) → [(ordinance, where, path)].
    bases = defaultdict(list)
    whole = defaultdict(set)    # act → FINMA ordinances whose ingress names the act, no article
    for d in delegations:
        if d["ordinance"] in finma_ords and d["act"] and d["art"]:
            bases[(d["act"], d["art"])].append({"ordinance": d["ordinance"], "where": d["where"], "path": d["path"]})
        elif d["ordinance"] in finma_ords and d["act"] and d["where"] == "Ingress":
            whole[d["act"]].add(d["ordinance"])

    clauses = []
    for act in acts:
        ab = act["abbrev"]
        if ab in finma_ords or ab in EMPLOYER:
            continue
        for a in parsed[ab]:
            if a.status != "inForce":
                continue
            # One clause per paragraph: a list is read as its introduction and its items.
            paras = {}
            for path, words, intro in a.texts:
                para = path.split("/")[0] if path else ""
                cur = paras.setdefault(para, [intro or "", []])
                cur[1].append(words)
            for para, (intro, items) in paras.items():
                text = g.norm_space(" ".join([intro] + items))
                if "FINMA" not in text:
                    continue
                k = kind_of(text)
                if not k:
                    continue
                site = a.id + ("/" + para if para else "")
                # Named: a FINMA ordinance names this article as a basis, in its ingress or in a
                # basis line. Basis lines often cite the paragraph with the substance rather than
                # the one with the power, so the article decides; `exact` marks the paragraph.
                by = [{**b, "exact": b["path"].split("/")[0] == para} for b in bases.get((ab, a.id), [])]
                sent = matching_sentence(text)
                clauses.append({"act": ab, "site": site, "kind": k, "heading": a.heading or "",
                                "sentence": sent if len(sent) < 500 else sent[:497] + "…",
                                "text": text if len(text) < 900 else text[:897] + "…", "by": by,
                                "circulars": circ_bases.get((ab, a.id), []),
                                # «gestützt auf die Liquiditätsverordnung»: an ordinance resting on
                                # the whole act, naming no article of it.
                                "wholeAct": sorted(whole.get(ab, ()))})

    # Bases that no detected clause covers: the ordinance rests on a provision whose
    # wording gives FINMA no rule-making task (e.g. a general power of the Federal Council).
    covered = {(c["act"], c["site"].split("/")[0]) for c in clauses}
    other_bases = [{"act": act_art[0], "art": act_art[1], **b} for act_art, bs in sorted(bases.items())
                   for b in bs if act_art not in covered]
    return finma_ords, clauses, other_bases


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    links = json.loads((ROOT / "docs" / "data" / "links.json").read_text())
    parsed = {a["abbrev"]: g.parse_act(g.CACHE / f"{a['abbrev']}.xml") for a in acts
              if not a["abbrev"].endswith("-FINMA")}
    finma_ords, clauses, other_bases = tasks(acts, parsed, links["delegations"], circular_bases())

    per_act = defaultdict(lambda: {"rules": 0, "authorisable": 0, "named": 0, "circularOnly": 0})
    for c in clauses:
        per_act[c["act"]][c["kind"]] += 1
        per_act[c["act"]]["named"] += bool(c["by"])
        per_act[c["act"]]["circularOnly"] += bool(c["circulars"]) and not c["by"]
    out = {"ordinances": finma_ords, "clauses": clauses, "otherBases": other_bases, "perAct": per_act}
    (ROOT / "docs" / "data" / "finma.json").write_text(json.dumps(out, ensure_ascii=False, indent=0) + "\n", encoding="utf-8")

    # Lean: the table, and its counts checked by the kernel.
    L = ["-- Generated by tools/finma_tasks.py. Do not edit by hand.", "",
         "set_option maxRecDepth 100000", "",
         "/-! FINMA's rule-making tasks in the acts and Federal Council ordinances, and the FINMA",
         "ordinances and circulars that name them as their basis. A clause neither names is not an",
         "error: a circular may rest on it without naming it, or FINMA may not use a power it «kann»",
         "use. -/", "",
         "namespace SwissLaw.Gen.FinmaTasks", "",
         "/-- How the clause gives FINMA rules to make. -/",
         "inductive Kind | rules | authorisable", "  deriving DecidableEq, Repr", "",
         "/-- One clause: act, site, kind, and the FINMA ordinances and circulars that name its",
         "article as basis. -/",
         "structure Clause where", "  act : String", "  site : String", "  kind : Kind",
         "  namedBy : List String", "  circulars : List String", "  deriving Repr", "",
         "def clauses : List Clause := ["]
    L.append(",\n".join(
        f"  {{ act := {g.lstr(c['act'])}, site := {g.lstr(c['site'])}, kind := .{c['kind']}, "
        f"namedBy := [{', '.join(g.lstr(b['ordinance']) for b in c['by'])}], "
        f"circulars := [{', '.join(g.lstr(x) for x in c['circulars'])}] }}" for c in clauses))
    n = len(clauses)
    nr = sum(c["kind"] == "rules" for c in clauses)
    nn = sum(bool(c["by"]) for c in clauses)
    nc = sum(bool(c["circulars"]) and not c["by"] for c in clauses)
    nx = sum(not c["circulars"] and not c["by"] for c in clauses)
    L += ["]", "",
          f"theorem clauses_count : clauses.length = {n} := by decide +kernel",
          f"theorem rules_count : (clauses.filter (·.kind = .rules)).length = {nr} := by decide +kernel",
          f"theorem named_count : (clauses.filter (·.namedBy ≠ [])).length = {nn} := by decide +kernel",
          "/-- Named by a circular but by no FINMA ordinance. -/",
          f"theorem circular_only_count : (clauses.filter (fun c => c.namedBy = [] ∧ c.circulars ≠ [])).length = {nc} := by decide +kernel",
          "/-- Named by neither. -/",
          f"theorem unnamed_count : (clauses.filter (fun c => c.namedBy = [] ∧ c.circulars = [])).length = {nx} := by decide +kernel",
          "", "end SwissLaw.Gen.FinmaTasks"]
    (ROOT / "SwissLaw" / "Gen" / "FinmaTasks.lean").write_text("\n".join(L) + "\n", encoding="utf-8")
    print(f"FINMA tasks: {n} clauses ({nr} rules, {n - nr} authorisable), {nn} named by a FINMA ordinance, "
          f"{nc} by a circular only, {nx} by neither; {len(other_bases)} other bases")


if __name__ == "__main__":
    main()
