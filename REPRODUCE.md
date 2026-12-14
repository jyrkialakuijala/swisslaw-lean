# Reproduce the structural layer

The files under `SwissLaw/Gen/` and `results/` are generated. To rebuild them
from the official sources:

```
python3 -I tools/fetch.py              # official Akoma Ntoso XML (German) -> .cache/fedlex/
python3 -I tools/fetch.py --lang FRA   # French, for the language comparison
python3 -I tools/fetch.py --lang ITA   # Italian
python3 -I tools/fetch.py --since 2020-01-01  # every earlier version in force since 1 January 2020
python3 -I tools/watch_fedlex.py       # versions on Fedlex the project does not use yet (exit 1 if any)
python3 -I tools/builder_test.py       # the consolidation builder against published versions
python3 -I tools/proposed.py --fetch   # consultation drafts (needs pdftotext): download and extract again
python3 -I tools/valid_on.py --fetch   # the dates of every act's consolidated versions (data/versions.json)
python3 -I tools/fetch.py --upcoming   # the versions of each step of tools/upcoming.json; fails if an act is out of date;
                                       # builds those Fedlex has no text of yet (tools/consolidate.py)
python3 -I tools/fetch_finma.py        # FINMA's circulars (PDF) -> .cache/finma/, untracked
python3 -I tools/circulars.py --extract  # their bases and citations -> data/circulars.json
python3 -I tools/srindex.py            # index of the collection in force -> .cache/sr-index.json
tools/pipeline.sh                      # generate, enrich, compare, norms, findings, circulars, FINMA tasks, the law of 2027 and 2029, sources, results, explorer
lake build
lake exe vectors > docs/data/vectors.json
lake exe api > docs/data/api.json
tools/audit.sh                         # proofs, axioms, quotations, manifest, imports
```

The document checker needs the same cache; its regression test is in the pipeline:

```
python3 -I tools/check_document.py --selftest            # the invented example in data/document-example/
python3 -I tools/check_document.py .cache/finma/*.pdf    # FINMA's circulars, read as documents
```

Further checks, each also run in CI unless noted:

```
node tools/check_vectors.mjs           # web calculators against the Lean definitions
python3 -I tools/check_dates.py        # calendar against Python datetime (needs python3-dateutil)
python3 -I tools/check_golden.py       # headline numbers unchanged (data/golden.json)
python3 -I tools/mutate.py             # each mutated rule breaks a theorem or test
python3 -I tools/recount.py            # independent recount (needs the cache; not in CI)
python3 -I tools/check_benchmark.py    # what must be reported is, what must not be is not
python3 -I tools/readings.py           # register of readings adopted (CI checks it is current)
python3 -I tools/recite.py             # independent reading of citations (needs regenerated data; not in CI)
```

`tools/acts.json` lists each act: abbreviation, SR number, ELI and the date of
the consolidated version. `fetch.py` asks the Fedlex SPARQL endpoint
(`https://fedlex.data.admin.ch/sparqlendpoint`) for the address of the German
XML of that version and downloads it. To move an act to a newer version,
change its date in `acts.json` and fetch all of it again, since `--force ABBREV` alone renews only
the German text and leaves the French and Italian of the version before in the cache:

```
python3 -I tools/fetch.py --force ABBREV
python3 -I tools/fetch.py --force --lang FRA ABBREV
python3 -I tools/fetch.py --force --lang ITA ABBREV
python3 -I tools/fetch.py --since 2020-01-01 ABBREV   # the version just replaced, as an earlier one
```

The dates of the versions in force on a given day can be listed with:

```sparql
PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?d WHERE {
  ?c jolux:isMemberOf <https://fedlex.data.admin.ch/eli/cc/2008/736> ;
     jolux:dateApplicability ?d .
} ORDER BY DESC(?d)
```

## When a step enters into force

`tools/upcoming.json` lists the dates ahead as steps; `tools/steps.py` names each by its year
(`Gen.Upcoming2027`, `docs/data/upcoming-2027.json`) and is the one place a tool asks for a
step's date, namespace or file. On the date of the first step its versions are the law in
force, and `tools/rollover.py` makes the project say so.

```sh
# Before the date: what the day will bring, in a copy of the tree (this tree is not touched).
python3 -I tools/rollover.py                  # what it would do
tools/rehearse.sh /path/to/an/empty/place     # applies it there, runs the pipeline and the build, lists what fails
git worktree remove --force /path/to/an/empty/place

# On or after the date.
git tag law-before-2027-01-01                 # the last state of the law before the step
python3 -I tools/rollover.py --apply          # acts.json, the cache, the circulars, upcoming.json, the modules' names
python3 -I tools/fetch.py --force FINMAG BankV ERV LiqV GwV-FINMA FinfraV FINMA-GebV RVV-FINMA LiqV-FINMA
python3 -I tools/fetch.py --force --lang FRA FINMAG BankV ERV LiqV GwV-FINMA FinfraV FINMA-GebV RVV-FINMA LiqV-FINMA
python3 -I tools/fetch.py --force --lang ITA FINMAG BankV ERV LiqV GwV-FINMA FinfraV FINMA-GebV RVV-FINMA LiqV-FINMA
python3 -I tools/srindex.py                   # the SR index with the acts the step brought
tools/pipeline.sh                             # sources/manifest.json: an xmlSha256 that differs from the one
                                              # rollover.py printed is a text Fedlex changed since
lake build
tools/audit.sh
python3 -I tools/check_golden.py              # read the list, then --update
```

`rollover.py` prints the same list for the step at hand. What stays by hand is what the
rehearsal lists: an in-force theorem that fails names a provision the step changed (the module
follows the new text, or its «before» side moves to `Gen.Dated.<Act>_<date>`); a quotation
`tools/check_quotes.py` no longer finds is of the outgoing wording; the example of
`tools/check_document.py --selftest` and the two modules of `tools/check_steps.py --selftest`
are of the step that left; and prose that says «from 2027» is read again.

Toolchain: Lean as pinned in `lean-toolchain`; Python 3 (standard library
only, except `python3-dateutil` for `check_dates.py`); Node.js for
`check_vectors.mjs`.
