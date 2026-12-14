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

Toolchain: Lean as pinned in `lean-toolchain`; Python 3 (standard library
only, except `python3-dateutil` for `check_dates.py`); Node.js for
`check_vectors.mjs`.
