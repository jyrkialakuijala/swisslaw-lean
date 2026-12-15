#!/bin/sh
# Regenerate everything derived from the Fedlex XML, in dependency order.
# Needs the cache: python3 -I tools/fetch.py (and --lang FRA, --lang ITA, --since 2020-01-01, --upcoming
# for the language and version comparisons). Then run lake build and tools/audit.sh.
set -e
cd "$(dirname "$0")/.."
python3 -I tools/generate.py        # structure, internal citations   → SwissLaw/Gen/<Act>.lean
python3 -I tools/enrich.py          # other acts, delegations, terms, history, hierarchy
python3 -I tools/annex_refs.py      # citations into annexes («Anhang 3 Ziff. 3.1 ERV») → SwissLaw/Gen/AnnexRefs.lean
python3 -I tools/basel_refs.py      # citations of the Basel standards against data/basel-registry.json → SwissLaw/Gen/BaselRefs.lean
python3 -I tools/foreign_refs.py    # citations of EU and foreign law, treaties, standards → SwissLaw/Gen/ForeignRefs.lean
python3 -I tools/defined_terms.py   # defined terms: definitions, uses, short forms used early → SwissLaw/Gen/DefinedTerms.lean
python3 -I tools/term_pairs.py      # defined terms in German, French and Italian → SwissLaw/Gen/TermPairs.lean
python3 -I tools/same_text.py       # paragraphs with the same wording in several acts → SwissLaw/Gen/SameText.lean
python3 -I tools/corrections.py     # editorial corrections (Berichtigungen) → SwissLaw/Gen/Corrections.lean
python3 -I tools/historical.py      # citations of earlier versions and repealed acts → SwissLaw/Gen/Historical.lean
python3 -I tools/moves.py           # provisions carried over from a replaced act → SwissLaw/Gen/Moves.lean
python3 -I tools/thresholds.py      # scales of amounts whose bands do not meet → results/thresholds.csv
python3 -I tools/amendments.py      # amendment footnotes read in full → SwissLaw/Gen/Amendments.lean
python3 -I tools/headings.py        # marginal notes in three languages → SwissLaw/Gen/Headings.lean
python3 -I tools/annex_articles.py  # citations of articles inside annexes → SwissLaw/Gen/AnnexArticleRefs.lean
python3 -I tools/compare.py         # French and Italian, earlier versions
python3 -I tools/norms.py           # rules layer                       → SwissLaw/Gen/Norms.lean
python3 -I tools/findings.py        # findings record (with tools/textchecks.py) → SwissLaw/Gen/Findings.lean
python3 -I tools/check_benchmark.py # must-report / must-stay-silent cases (data/benchmark)
python3 -I tools/recite.py          # independent second reading of citations → results/recite.csv
python3 -I tools/readings.py        # register of readings adopted      → docs/data/readings.json
python3 -I tools/circulars.py       # FINMA circulars: bases, citations → SwissLaw/Gen/Circulars.lean
python3 -I tools/finma_tasks.py     # FINMA's tasks and its ordinances  → SwissLaw/Gen/FinmaTasks.lean
python3 -I tools/council_tasks.py   # delegations to the Federal Council and the ordinances naming them → SwissLaw/Gen/CouncilTasks.lean
python3 -I tools/upcoming.py        # the law of each step of tools/upcoming.json → SwissLaw/Gen/Upcoming*.lean
python3 -I tools/proposed.py        # consultation drafts, apart from law → SwissLaw/Gen/Proposed.lean
python3 -I tools/finma_projects.py  # FINMA's announced projects as dated steps → SwissLaw/Gen/FinmaProjects.lean
python3 -I tools/timeline.py        # a timeline per formalized provision → SwissLaw/Gen/Timeline.lean, docs/data/timeline.json
python3 -I tools/concordance.py     # circulars 2013/7, 2015/2, 2019/1: each margin number and the provision replacing it → results/concordance.csv
python3 -I tools/annex_tables.py    # the rate tables of LiqV Anhänge 2–5 as typed data → SwissLaw/Gen/AnnexTables.lean
python3 -I tools/flat_rates.py      # the flat tax rates by industry (SaldoV-ESTV, Anhang) → SwissLaw/Gen/FlatRates.lean
python3 -I tools/calendar_ics.py    # the dated steps as a calendar → docs/data/law-ahead.ics
python3 -I tools/valid_on.py        # the version of every act that applies on a day → SwissLaw/Gen/ValidOn.lean
python3 -I tools/as_lag.py          # the lag between the AS and the Fedlex consolidation → results/as-lag.csv
python3 -I tools/as_dates.py        # footnote dates against the AS publications → results/as-dates.csv
python3 -I tools/dated.py           # act structures indexed by date → SwissLaw/Gen/Dated.lean, Gen/Dated/
python3 -I tools/step_params.py     # the parameter register under the text of each step → results/step-params.json
python3 -I tools/check_document.py --selftest   # the document checker on its invented example
python3 -I tools/doc_score.py                   # precision and recall on the labelled invented documents
python3 -I tools/mutate_tools.py                # each mutated tool fails its test (ROADMAP 177)
for a in $(python3 -I -c "import json; print(' '.join(x['abbrev'] for x in json.load(open('tools/acts.json'))))"); do
  python3 -I tools/totext.py "$a" > /dev/null
done
python3 -I tools/second_rendering.py  # the texts against Fedlex's HTML → results/second-rendering.csv
python3 -I tools/sr_cited.py       # the part of the SR index the results refer to → docs/data/sr-index.json
python3 -I tools/results.py         # counts, JSONL, SQLite, manifest
python3 -I tools/proposals.py       # open editorial findings by addressee → results/proposals.md
python3 -I tools/explore.py         # findings explorer                 → docs/data/explore.json
python3 -I tools/charts.py          # static charts  → docs/media/
python3 -I tools/video.py           # video          → docs/media/amendments.mp4
