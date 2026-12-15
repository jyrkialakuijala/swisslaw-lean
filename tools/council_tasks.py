#!/usr/bin/env python3
"""Delegations to the Federal Council that no ordinance of the project names as its basis.

  python3 -I tools/council_tasks.py

In every federal act of the project (BankG, FINMAG, GwG, FINIG, FIDLEG, KAG, FinfraG, PfG,
BEG, StGB), the clauses that give the Federal Council rules to make: «Der Bundesrat regelt
…», «erlässt …», «bestimmt …», «legt … fest», «kann … vorsehen», «regelt der Bundesrat»,
«Der Bundesrat ist ermächtigt, … zu erlassen». Clauses with «kann» are powers; the others
are tasks. Case-by-case decisions («im Einzelfall», «durch Verfügung») and the Council's
other acts (electing, approving, setting the date of entry into force) are left out.

The Federal Council ordinances name their bases in their ingress and in the basis lines
of their articles (tools/enrich.py, docs/data/links.json). A clause is named when an
ordinance of the project names its article. A clause nobody names may be carried out by an
ordinance outside the project, by one that rests on the whole act («gestützt auf das
Bankengesetz») without naming the article, or not at all; for a task (not a power) the
last would leave the act incomplete. The list is a map for reading, not a list of faults.

Writes results/council-tasks.csv, docs/data/council-tasks.json and
SwissLaw/Gen/CouncilTasks.lean (the counts, and the unnamed tasks, checked by the kernel).
"""
import csv, json, pathlib, re, sys
from collections import Counter, defaultdict

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate as g  # noqa: E402
import finma_tasks as ft  # noqa: E402

ROOT = g.ROOT
OUT = ROOT / "SwissLaw" / "Gen" / "CouncilTasks.lean"
STATUTES = ["FINMAG", "BankG", "GwG", "FINIG", "FIDLEG", "KAG", "FinfraG", "PfG", "BEG", "StGB", "MWSTG", "OR", "SchKG", "VStrR", "VAG", "VStG", "StG", "DBG"]
VERB = (r"(?:regelt|erlässt|bestimmt|legt\b[^.;:]{0,160}?\bfest|konkretisiert|präzisiert|umschreibt|bezeichnet"
        r"|(?<=kann\s)[^.;:]{0,160}?\b(?:vorsehen|festlegen|regeln|näher regeln|erlassen|bestimmen|vorschreiben|"
        r"präzisieren|konkretisieren|bezeichnen|ausnehmen|befreien|unterstellen|erhöhen|senken|anpassen))\b")
RULES = re.compile(r"\b[Dd]er Bundesrat\s+(?:kann\s+)?(?:[^.;:]{0,80}?\s)?" + VERB)
RULES_MORE = re.compile(
    r"\b(?:regelt|erlässt|bestimmt|konkretisiert|präzisiert|bezeichnet)\s+der Bundesrat\b|\blegt der Bundesrat\b[^.;:]{0,160}?\bfest\b"
    r"|\bkann der Bundesrat\b[^.;:]{0,160}?\b(?:vorsehen|festlegen|regeln|erlassen|bestimmen|vorschreiben|ausnehmen|befreien|unterstellen|anpassen)\b"
    r"|\b[Dd]er Bundesrat ist ermächtigt\b[^.;:]{0,200}?\b(?:zu erlassen|zu regeln|festzulegen|vorzusehen)"
    r"|\bauf dem Verordnungsweg\b|\bdurch Verordnung\b")
OTHER = re.compile(r"\bwählt\b|\bgenehmigt\b|\bernennt\b|\bbeaufsichtigt\b|\bentscheidet\b|\berstattet\b")
COUNCIL_ORDS = {"BankV", "ERV", "LiqV", "GwV", "FIDLEV", "FinfraV", "KKV", "FINIV", "FINMAG-V", "FINMA-GebV",
                "FINMA-PV", "AOV", "FINMA-PersV", "PfV"}


def kind_of(text):
    for s in ft.sentences(text):
        # Setting the date of entry into force is a decision, not rule-making; «auf dem
        # Verordnungsweg» counts only where the Council is named («… durch: die FINMA» is not).
        if ft.CASE.search(s) or re.search(r"Inkrafttreten", s):
            continue
        if not RULES.search(s) and not re.search(r"Bundesrat", s):
            continue
        m = RULES.search(s) or RULES_MORE.search(s)
        if m and not (OTHER.search(m.group(0)) and not re.search(r"regelt|erlässt|legt|kann", m.group(0))):
            return ("power" if re.search(r"\bkann\b", m.group(0)) else "task"), s
    return None, None


def main():
    acts = json.loads((ROOT / "tools" / "acts.json").read_text())
    links = json.loads((ROOT / "docs" / "data" / "links.json").read_text())
    bases, whole = defaultdict(list), defaultdict(set)
    for d in links["delegations"]:
        if d["ordinance"] not in COUNCIL_ORDS or not d["act"]:
            continue
        if d["art"]:
            bases[(d["act"], d["art"])].append(d["ordinance"])
        elif d["where"] == "Ingress":
            whole[d["act"]].add(d["ordinance"])
    present = {a["abbrev"] for a in acts}
    rows = []
    for ab in STATUTES:
        if ab not in present:
            continue
        for a in g.parse_act(g.CACHE / f"{ab}.xml"):
            if a.status != "inForce":
                continue
            paras = {}
            for path, words, intro in a.texts:
                para = path.split("/")[0] if path else ""
                cur = paras.setdefault(para, [intro or "", []])
                cur[1].append(words)
            for para, (intro, items) in paras.items():
                text = g.norm_space(" ".join([intro] + items))
                if "Bundesrat" not in text and "Verordnung" not in text:
                    continue
                k, sent = kind_of(text)
                if not k:
                    continue
                by = sorted(set(bases.get((ab, a.id), [])))
                rows.append({"act": ab, "site": a.id + ("/" + para if para else ""), "kind": k,
                             "namedBy": " ".join(by), "wholeAct": " ".join(sorted(whole.get(ab, ()))),
                             "sentence": sent if len(sent) < 400 else sent[:397] + "…"})
    with open(ROOT / "results" / "council-tasks.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, ["act", "site", "kind", "namedBy", "wholeAct", "sentence"])
        w.writeheader()
        w.writerows(rows)
    (ROOT / "docs" / "data" / "council-tasks.json").write_text(json.dumps(rows, ensure_ascii=False, indent=0) + "\n")
    open_tasks = [r for r in rows if r["kind"] == "task" and not r["namedBy"]]
    kinds = Counter(r["kind"] for r in rows)
    L = ["-- Generated by tools/council_tasks.py. Do not edit by hand.", "import SwissLaw.Basic", "",
         "set_option maxRecDepth 100000", "",
         "/-!", "# Delegations to the Federal Council", "",
         "The clauses of the federal acts that give the Federal Council rules to make (a task, or",
         "with «kann» a power), with the Federal Council ordinances of the project that name the",
         "article as their basis. A clause nobody names may rest with an ordinance outside the",
         "project or one resting on the whole act; it is a place to read, not a fault.", "-/", "",
         "namespace SwissLaw.Gen.CouncilTasks", "",
         "inductive Kind | task | power", "  deriving DecidableEq, Repr", "",
         "structure Clause where", "  act : String", "  site : String", "  kind : Kind",
         "  namedBy : List String", "  deriving Repr, DecidableEq", "",
         "def clauses : List Clause := ["]
    L.append(",\n".join(f"  ⟨{g.lstr(r['act'])}, {g.lstr(r['site'])}, .{r['kind']}, "
                        f"[{', '.join(g.lstr(x) for x in r['namedBy'].split())}]⟩" for r in rows))
    L += ["]", "",
          f"theorem counts : ((clauses.filter (·.kind = .task)).length, (clauses.filter (·.kind = .power)).length,",
          f"    (clauses.filter (·.namedBy ≠ [])).length) = ({kinds['task']}, {kinds['power']}, "
          f"{sum(1 for r in rows if r['namedBy'])}) := by decide +kernel", "",
          "/-- Tasks (not powers) that no Federal Council ordinance of the project names: exactly these. -/",
          "theorem unnamed_tasks : (clauses.filter (fun c => c.kind = .task ∧ c.namedBy = [])).map (fun c => (c.act, c.site)) = ["
          + ", ".join(f"({g.lstr(r['act'])}, {g.lstr(r['site'])})" for r in open_tasks) + "] := by decide +kernel", "",
          "end SwissLaw.Gen.CouncilTasks", ""]
    OUT.write_text("\n".join(L), encoding="utf-8")
    per = Counter(r["act"] for r in open_tasks)
    print(f"council_tasks: {len(rows)} delegations to the Federal Council ({dict(kinds)}); "
          f"{sum(1 for r in rows if r['namedBy'])} named by an ordinance of the project; "
          f"{len(open_tasks)} tasks named by none: {dict(per)}")


if __name__ == "__main__":
    main()
