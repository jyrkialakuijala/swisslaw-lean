# Contributing

## The layers

| Layer | Where | Written by | Changed how |
|---|---|---|---|
| Structure | `SwissLaw/Gen/<Act>.lean`, `Gen/CrossRefs.lean` | `tools/generate.py`, `tools/enrich.py` | change the generator, run `tools/pipeline.sh` |
| Rules | `SwissLaw/Gen/Norms.lean` | `tools/norms.py` from the structure and the meaning layer's in-force theorems | regenerate |
| Findings | `SwissLaw/Gen/Findings.lean` | `tools/findings.py` from `data/findings.json`, `data/verify/` and the detectors | edit the data, regenerate |
| Meaning | `SwissLaw/<Act>/*.lean`, `SwissLaw/Time.lean`, … | hand | edit |

Never edit a file under `SwissLaw/Gen/` by hand.

## A new formal model

- **One module per topic**, imported from `SwissLaw.lean` (the audit fails otherwise).
- **Quote the German text** in the docstring of the definition that formalizes it, in «…», word for word from `sources/` (`tools/check_quotes.py`). Paraphrase without guillemets. French or Italian wording goes in straight double quotes ("pari o inferiore"); it is checked against the French and Italian texts.
- **Adopted readings.** State every reading adopted where it is made, tagged with the provision it reads: "Reading adopted [FIDLEG Art. 5 Abs. 2]: …" (several provisions separated by ";"), with the counter-reading if one is obvious. `tools/readings.py` stops on a note without a valid tag.
- **Legal assessments are inputs.** Suspicion, materiality, unity of subject matter and the like are fields the caller sets.
- **The in-force theorem.** End the module with a theorem that every provision it formalizes is in force:
  `Gen.<Act>.act.allInForce [("art", "path"), …] = true := by decide +kernel`. `tools/norms.py` reads these lists to link the rules layer to your module.
- **Proofs.** No `sorry`, `admit`, `native_decide` or new axioms. Use `decide +kernel` or `omega` for finite facts. Do not raise `maxHeartbeats` in hand-written modules.
- **Worked examples.** Use invented parties only ("Bank A", "Client X"). Never name a real institution or company.
- **Mutation test.** If the model has a statutory constant, add a mutation for it to `tools/mutate.py`.

## A new finding

1. **Add it to `data/findings.json`.**
   - Fields: id, family (reference, numbering, wording, logic or outdated), basis (proved or reading), act, site, summary.
   - A proved finding names its theorem relative to `SwissLaw`.
   - The summary claims no more than the theorem proves.
   - A reading finding says what reading it rests on.
2. **Record a second reading** in `data/verify/<id>.json`, made by someone other than the author of the finding.
   - Fields: verdict (confirmed, corrected or disputed), the provisions read, a note, and the counter-reading.
   - `tools/findings.py` refuses a finding without a second reading, or with a disputed one.
3. **Never add the bases together** in any headline number.

## Before a pull request

```
tools/pipeline.sh          # only if a generator or the sources changed
lake build
tools/audit.sh
python3 -I tools/check_golden.py   # if numbers moved on purpose: --update, and say why in CHANGELOG.md
python3 -I tools/mutate.py
lake exe vectors && node tools/check_vectors.mjs   # if a calculator or its Lean rule changed
lake exe api                                       # if a declaration or docstring changed: docs/data/api.json
python3 -I tools/readings.py && python3 -I tools/explore.py   # if a reading or a finding changed
```

CI runs all of these and fails on a difference in the generated files.

Errors found in published work go into `CORRECTIONS.md`. Proposals that were looked into and
declined are in `DECISIONS.md` with the reasons: read it before proposing a change of design.

## The public surface

- **What may be shown:**
  - the Lean library;
  - the generated data under `docs/data/` and `results/`;
  - the source texts under `sources/` (official texts, at most 10 MB in total);
  - the pages under `docs/`.
- **What stays in the untracked cache:** `.cache/`, which holds the XML and the index of the whole collection.
- **Examples:** none may name a real bank, company or person.
