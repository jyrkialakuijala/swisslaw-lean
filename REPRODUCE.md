# Reproduce the structural layer

The files under `SwissLaw/Gen/` and `results/` are generated. To rebuild them
from the official sources:

```
python3 -I tools/fetch.py        # official Akoma Ntoso XML -> .cache/fedlex/
python3 -I tools/generate.py     # -> SwissLaw/Gen/*.lean, SwissLaw/Gen.lean, results/
lake build
tools/audit.sh
```

`tools/acts.json` lists each act: abbreviation, SR number, ELI and the date of
the consolidated version. `fetch.py` asks the Fedlex SPARQL endpoint
(`https://fedlex.data.admin.ch/sparqlendpoint`) for the address of the German
XML of that version and downloads it. To move an act to a newer version,
change its date in `acts.json` and run `fetch.py --force ABBREV`.

The dates of the versions in force on a given day can be listed with:

```sparql
PREFIX jolux: <http://data.legilux.public.lu/resource/ontology/jolux#>
SELECT ?d WHERE {
  ?c jolux:isMemberOf <https://fedlex.data.admin.ch/eli/cc/2008/736> ;
     jolux:dateApplicability ?d .
} ORDER BY DESC(?d)
```

Toolchain: Lean as pinned in `lean-toolchain`, Python 3 (standard library
only).
