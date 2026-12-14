# Decisions: what reviews proposed and was declined

Reviews of this repository keep arriving at the same proposals. This file lists the ones that
were looked into and declined, each with the reason, so that the next reviewer can skip them or
bring an argument the reason does not answer. A claim listed here is not a defect to report
again; a new fact that defeats the reason is.

Claims that were right are fixed (see `CHANGELOG.md`) or open (`ROADMAP.md`, section P). The
identifiers in brackets are those of the review of December 2026 (115 claims: about 60 right,
25 partly right, 30 declined).

## Languages

**German is the witness language; French and Italian are compared, not carried.** The generated
structures (`SwissLaw/Gen/<Act>.lean`), the texts under `sources/`, the quotations in docstrings
and the form of every citation («Art. 5 Abs. 2 Bst. a») are German. The three versions are
equally authentic, and the French and Italian XML are read: `tools/compare.py` (structure and
citations), `tools/textchecks.py` (quantities, bounds, dates), `tools/headings.py`,
`tools/term_pairs.py`. What they find is in `results/language-checks.csv` and the findings.
Declined, for that reason:

- French and Italian quotations, or translations of the German ones, beside each formalized
  provision, and a language field on `Act` or a siglum in the generated modules
  [Ta02edd4e, T9f113493, T00798838, Td2403ca3]. The one-sided flags still to be read are
  ROADMAP 302; BV Art. 131 Abs. 3 («10 Prozent» / «un dixième») is one of them, not a divergence
  in substance.
- French or Italian abbreviations («al.», «let.», «cpv.») in the findings on those texts, and
  French or Italian act abbreviations or SR numbers as columns of `results/headings.csv`
  [Ta8007aa7, T858b74f5]. Every results file is keyed by the project's abbreviation; the SR number
  is one join away (`acts` in `results/swisslaw.sqlite`).
- Typography and abbreviation checks on the French and Italian texts [T3380ffc0]. The
  heuristics are for German compounds; the section of `tools/textchecks.py` is headed so.
- French and Italian texts in `sources/manifest.json` [T0fe93849]. `sources/` is German only, to
  stay inside its size budget (`tools/audit.sh`). The French and Italian XML are pinned by
  SHA-256 in `data/snapshot.json`.
- A structured classification of each language divergence beyond its id, family and the columns
  of `results/language-checks.csv` [Tac3bd6ea]: nothing consumes more.

Modal verbs, connectives and negations are not compared across languages; that was tried and
dropped (ROADMAP 301, and the docstring of `tools/textchecks.py`).

## Layout of the modules

- **A module that quotes a wording a later step changes formalizes that step too**, in a section
  of its own with its own in-force theorem against `Gen.Upcoming*` (README, "Building" and "The law on 1 January 2027"). So
  a module of the law in force may import `SwissLaw.Gen.Upcoming2027.<Act>`, and a rule of 2027 may
  stand without a date parameter under a heading that says 2027, with the wording before it as
  a second definition (`Mortgages.ltv` and `Changes2027.ltv2026`). A single date-indexed selector
  for every rule is not planned [T5f78ffdf, T628348e2]; `StepExamples.lean` runs the rules per
  step.
- **Ordinances stand in the folder of their act** (`SwissLaw/BankG/Insolvency.lean` is the
  InsV-FINMA), and a module may pair an ordinance article with the FINMA ordinance that implements
  it. Each in-force theorem names each act separately. Folders by rank would break every
  namespace for no gain in checking [T262941dd, T9e8eb2de].
- **`Category` (Anhang 3 BankV) is defined in `ERV/Capital.lean`**, where it is first needed, and
  `BankG/Category.lean` imports it. There is no cycle [T0aaf1638].
- **Day numbers written as literals in two modules** (`ERV/OutputFloor.lean`,
  `ERV/Transitional.lean`) are each proved equal to `Date.toDays` of their date; a mismatch
  cannot build, and `omega` needs the literals [T19b64d7e].
- **`Act.version` is a `String`, and a rule that the statute states by calendar year takes the
  year as a `Nat`** («im Jahr 2025», Art. 148d ERV). The version is written only by
  `tools/generate.py` [Te3a84504].
- **The version of an act is stated once**, in `Gen/<Act>.lean`; `Gen/Norms.lean` imports it and
  does not repeat it. The rows of `tools/textchecks.py` carry the act, from which version and SR
  number follow; they carry no legal rank because nothing reads one [Te2b850c9, T71976ac0].

## What a model contains

- **No case law, doctrine or administrative practice.** A «Reading adopted» note states the
  reading and the provision it reads; it does not cite authorities, and it names the
  counter-reading only where one is obvious (README, "Scope & Limitations"; CONTRIBUTING)
  [Tdcee8823].
- **Discretion of FINMA in the individual case is left out and said so where it is left out**
  (`ERV/OperationalRisk.lean`, `ERV/Concentration.lean`, `BankG/Category.lean`). A theorem about
  such a rule is a theorem about the rule as modelled.
- **German terms of art stay German in English docstrings**, in «…», and module headers open
  with their roadmap item. Anonymous constructors with positional booleans are used in theorem
  statements throughout [T634f03bd, Tce0be649].
- **BV-194-textual-limit is a proved conditional**, and its summary states the condition:
  `textual_limit_removable` proves what follows *if* the limit binds only while the text states
  it [T2d01c04f, second half]. (The first half, BV-141-urgent-short, was right and is fixed: the
  literal reading is now modelled.)
- **Article-level amendment notes count for every subdivision of the article** in the timeline,
  as its docstring says: the vote of 2002 at the heading of BV Art. 196 and 197 appears under
  each Ziffer. It never sets a `since` date [T038af6fd].
- **Footnotes are left out of the plain texts** (`tools/totext.py`) and of the structure
  (`tools/generate.py`); they are read by `tools/amendments.py`, `tools/corrections.py`,
  `tools/enrich.py` and `tools/annex_refs.py` [T961b381e, that part].
- **Adopted readings are listed among the findings as family `wording`, severity medium**,
  collected and not judged again (README, "Findings"; `tools/readings.py`) [Ta087f9d5,
  Tea7a1c9b, that part]. What the explorer says about them is open (ROADMAP 333).
- **`definedTerms` in `results/counts.json` is 67**: the terms of the «Begriffe» articles, as
  the README says beside the 595 of `results/defined-terms.csv` [Tdc79a5fe].

## Checks

- **`tools/check_quotes.py` looks for a quotation in the act named before it and then in every
  act.** Restricting it to the act named would reject 107 correct quotations, because the
  nearest name is often another act [T06d2c97e]. Its docstring now says what it checks.
- **`compare.py` and `norms.py` read only `Gen.<Act>.act.allInForce`**, on purpose: they are
  about the law in force [Tf754190f, that part].
- **Zero exposures need no test vectors against the web calculators**: the rate comparisons
  cross-multiply and never divide, so zero cannot make Lean and JavaScript differ. SA-CCR has no
  web calculator [Tf143aa91].
- **The Python `stale` in `tools/valid_on.py` and the Lean `staleOn` differ only on an empty
  list of versions**, which `modelled_listed` already rejects: a failed build, not a false
  theorem [T3a6b6a95].
- **The second reading of a finding is by a reader of the same kind as the first**, and
  `VERIFICATION.md` says so. A reviewer field that anyone can fill in would not prove
  independence [T3176a754].
- **`tools/slow_theorems.py` is not run in CI** because timings vary from run to run;
  `VERIFICATION.md` gives the measured figure [T1b1e6521].

## Tools and the network

- **Fetchers read today's date** (`fetch.py --upcoming`, `srindex.py`, `valid_on.py`,
  `as_lag.py`): they ask Fedlex what it lists today, and the day asked is a recorded fact, not a
  parameter. `watch_fedlex.py` has `--today` because it is tested [T78b4a8fc].
- **`pdf_text` in `tools/textchecks.py` fetches only under `--pdf`**; the pipeline reads
  `data/typography-pdf.json` and never fetches [Tc8c38317].
- **`tools/watch_fedlex.py` reports the act and the dates only.** It sends one SPARQL query and
  downloads nothing, by design; which articles changed is found by running the pipeline
  [Tead20248].
- **The whole SR (some 5 000 acts) is not the scope.** The size budget of `sources/` and the
  cost of the kernel checks are chosen for the acts listed in `tools/acts.json` [T9b6bbfed].

## Claims that were false as stated

For the record, so that the same reading is not made again:

- `--history 3` instead of `--since 2020-01-01` would not break the build: `circulars.py`
  recomputes from the cached history before `dated.py` runs. The generated files would differ
  [T8e9b4d7e]; the instructions are corrected.
- A missing XML does not pass the pipeline silently: `totext.py`, the audit and the golden
  numbers each stop on it [T95bf4cb2]; `generate.py` now stops too.
- The counts of second readings agree across `IMPROVEMENTS.md`, `CORRECTIONS.md` and
  `VERIFICATION.md` [T06cbf644]; only the introduction of `ROADMAP.md` was stale.
