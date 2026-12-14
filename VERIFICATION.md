# Verification

How the claims of this project are checked, and what each check does not
cover. Every command is in `REPRODUCE.md`; CI runs all of them except the
recount, which needs the downloaded XML.

## Proofs

`tools/audit.sh`:

- **Forbidden constructs.** No `sorry`, `admit`, `native_decide` or `axiom` appears in the sources.
- **Axioms.** Every theorem under `SwissLaw` depends only on `propext`, `Quot.sound` and `Classical.choice` (`tools/AuditAxioms.lean`, which walks the environment).
- **Quotations.** Every «…» quotation in a hand-written module is found verbatim in `sources/`: 1382 of 1382 (`tools/check_quotes.py`). This proves only that the words exist. Whether they belong to the cited provision is checked by reading.
- **French and Italian quotations.** These are written in straight double quotes ("égal ou inférieur"). Each one of three words or more is looked for in the French and Italian XML of the Fedlex cache, annexes and versions ahead included: 3 of 3. There are only three so far. Without the cache (in CI) this part is skipped and the output says so.
- **Source texts.** These match `sources/manifest.json` (SHA-256 of each text and of the XML it came from) and stay under 10 MB.
- **Module imports.** Every module is imported by a root, so nothing goes unbuilt.

## Executable rules against independent implementations

| Check | What is compared | Cases |
|---|---|---|
| `tools/check_vectors.mjs` | web calculators (`docs/calc.js`) against Lean, on random inputs from `lake exe vectors` (StdGen, seed 2026) | 2 752 |
| `tools/check_dates.py` | `Date`, `easter`, `periodEnd`, `periodEndSuspended` against Python `datetime`, `dateutil.easter` and a day-by-day reimplementation of Art. 44–46 BGG | 4 200 values |
| `tools/check_independent.py` | LCR (Basel formula, exact fractions), netting by rank (min cut), software deduction (exact fractions), every outflow rate of Anhang 2 LiqV (an agent's transcription of the statute), the majorities of Art. 142 BV (cantons read from Art. 1 and 142 BV) and the capital status of ERV Art. 42–44 and Anhang 8 (positions at the thresholds included) against the Lean vectors | 3 065 |
| `SwissLaw/Time.lean` | `ofDays ∘ toDays` is the identity on every day 1950–2099; Easter lies in 22 March – 25 April for 1583–2299 (kernel) | 54 787 days, 717 years |

## Slow theorems and the pinned toolchain

`tools/slow_theorems.py` runs Lean's profiler on every module and lists the declarations that take
longest. It is not run in CI and writes nothing into the repository, since timings vary from run
to run.

On the reference machine the library spends 1221 s on 339 steps over half a second. The slowest
are the language-variant checks of `Gen/TermPairs` (129 s and 110 s), the calendar's range
theorems in `Time.lean` (about 70 s each), and the path checks of `PathCheck.lean` (70 s and 64 s).

CI pins what it runs by hash:
- the actions, by commit;
- the elan installer, by SHA-256 of release v4.5.0;
- the `lean` and `lake` binaries of the toolchain named in `lean-toolchain`, by SHA-256.

A moved tag or a replaced release fails the build instead of changing it.

## Rounding

The modules that say they round in the cautious direction prove it (ROADMAP 181):
- `rateOfCeil_cautious` (Money), and `ppmOfCeil_cautious` and `pctOf_cautious` (ERV.Systemic): never below the exact amount, less than a franc above it;
- `rwa_cautious` (ERV.OutputFloor): never below the floor share of the standardised amount;
- `threshold1_cautious`, `threshold2_cautious` and `deduction1_cautious` (ERV.ThresholdDeductions): thresholds never above 10 % of their base, and the deduction never below the exact share;
- `prudential_cautious` (ERV.Software): never below the straight-line amount.

## Worked examples

`tools/worked_examples.py` (in `tools/audit.sh`) counts the definitions reached by an `example`,
`#guard` or `#eval` with concrete figures. A definition counts as reached if an example names it,
or names a definition that uses it. Theorems do not count. 816 of 1162 definitions are reached.

The other 346 are listed in `data/worked-examples-missing.txt`, and the list may only shrink. A
new definition without an example fails the audit, and so does one that gains an example while
still listed. Matching is by the short name, so two definitions of the same name in different
modules count as one, which can overstate the reach slightly.

## Independent review of the modules of 2027 and 2029

Four agents, each given only the modules and the statute texts, read the 18 modules that formalize the rules entering into force in 2027 and 2029. Their records are in `data/verify/modules/`, one per module, with:
- every provision compared;
- each issue, with its severity and the best defence of the module's reading;
- a status (`fixed` or `open`).

- **Figures:** no rate, threshold, weight, cap or deadline was found wrong, and every worked example was recomputed by hand.
- **Four modules were confirmed without issues:** Software, SystemicTable, Horizon90 and RetailClassifiers.
- **30 issues in the other 14: two of severity 3, 13 of severity 2, 15 of severity 1.**
  - **Severity 3, both fixed:**
    - Term deposits of more than 30 days were counted as retail outflows. They take their share of the deposit-insurance cap but «sind nicht zu berücksichtigen» (Anhang 2 Ziff. 1.1 LiqV).
    - The ERV's list of the changes of 2027 lacked the new size buckets of Anhang 9 Ziff. 2.
  - **Two severity-1 issues, fixed:** a theorem weaker than its docstring (`collateral_half`), and a docstring with the wrong count (`linked_mixed`).
  - **The open issues** are mostly conditions the modules leave out. Examples: the limits LiqV-FINMA 2027 places on HQLA (Art. 20, 22, 23, 32); the cooperation agreement of Art. 78 FinfraG; prior-ranking claims in Art. 72a ERV; the transitional rule of Art. 33 RVV-FINMA.
  - **One open issue is a conflict between two modules:** a bank deposit under an agreement of Art. 56 Abs. 2 LiqV-FINMA is operative in `Outflows` and non-operative in `OperativeDerivatives` for banks of categories 4 and 5.

## The texts against a second rendering

`tools/totext.py` renders the texts of `sources/` from the Akoma Ntoso XML. `tools/second_rendering.py` (in the pipeline) compares them with Fedlex's own HTML of the same versions, a second rendering made by Fedlex's pipeline.

- **Articles:** each article is compared as a sequence of words, without footnotes. 3648 of 3662 are word for word the same.
- **Headings:** each heading of the body must be a line of the text. All 905 are.
- **The first run found three defects of the renderer, now fixed:**
  - the headings of the final and transitional provisions of amendments («Schlussbestimmungen der Änderung vom 11. März 1971», 8 in BankG alone), whose paragraphs had run on from the article before;
  - a line break between two words, rendered as nothing (118 places, «kollektivenKapitalanlagen»);
  - the cells of a table inside an article, run together.
- **The 14 differences left are recorded with their reasons** in `data/second-rendering-reviewed.json`:
  - eleven are words with no space between them in Fedlex's XML that the HTML separates («Inhaltdes Geschäftsberichts», Art. 30 BankV);
  - three are the HTML's own presentation.
- Annexes are not compared.

## Unused hypotheses and definitions

`tools/lint.py` (in `tools/audit.sh`) runs `tools/Lint.lean` on the built library.

- **Hypotheses.** A hypothesis of a theorem that the proof term never mentions fails the audit: the theorem would hold without it. None does. Lean's own linter is syntactic and passes a hypothesis named `_h`, or one that `omega` or `simp` had at hand but did not need. This check sees those. It does not see a hypothesis that `omega` or `simp_all` put into the proof without needing it, because those tactics mention every hypothesis in context.
- **Definitions.** A definition that no declaration refers to and that no code names (examples, `#guard`, other modules, the command-line tools; comments do not count) is listed in `data/unused-definitions.txt`: 98 at present, among them the SA-CCR correlation and the margined EAD. The list may only shrink. A definition counts as used if any code names a definition with the same last name component, so the list may miss a few.

## Mutation test

`tools/mutate.py` changes one statutory constant or comparison at a time. Examples:

- 100 000 → 100 001 francs (Art. 37a BankG);
- 12,86 % → 12,80 % (Art. 129 ERV);
- 25 % → 24 % (Art. 56 GwV-FINMA);
- a tie of the cantons → acceptance (Art. 142 BV);
- 10 % → 11 % per issuer (Art. 78 KKV);
- the lump sum of Art. 16 FINMA-GebV from ten institutions instead of more than ten.

For each change it checks that a theorem or test in the same module then fails.

- **Current result:** 33 of 33 caught.
- **The second round (ROADMAP 176) added 23 mutations in the newer modules; 9 survived at first.**
  - The four in rules now have worked examples from the statute: the stand-alone NSFR floor of 0,8, the outflow rates of Anhang 2 Ziff. 5.7 and 8.1.4, a bankruptcy-remote margin, and the 2 % look-through threshold for category 3.
  - Five constants no rule uses yet are pinned to the statute's figure: the countercyclical cap, the corporate fine cap, the sandbox cap, the flat fee base of FINMA-GebV and the seven-day payout deadlines.
- **The first run caught 7 of 8.** Nothing pinned the first day of the summer suspension of Art. 46 BGG, so every edge of the three suspension periods is now tested.

## Mutation test of the Python tools

`tools/mutate_tools.py` (in `tools/pipeline.sh`; it needs the Fedlex cache) does the same for the tools: 27 mutations in the document checker, the matcher of moved provisions, the threshold checker, the random number generator, the consolidation builder, the step checker, the scorer of the labelled documents and the recall benchmark. Each runs in a scratch copy of the repository, so a mutated tool writes nothing into the working tree, and each must make the tool's self-test fail.

- **Current result:** 27 of 27 caught.
- **The first run caught 15 of 27.** The twelve survivors each got a test: a quotation before its citation, the normalisation of quotations, a version in force from its first day (`in_force_on`), the severity of a failing citation, Fedlex anchors, `below()` rejecting the biased top of the range, printed order of paragraphs and their insertion, provisions sharing only boilerplate, precision and recall on invented flags, and a finding about a subdivision counting for its article.
- **One survivor was a bug.** French and Italian citations of an article with a Latin suffix («art. 5bis LBA») were not read: the optional letter took the «b» of «bis». They are now.

## Independent recount of the structure

`tools/recount.py` shares no code with the generator. It reads the raw XML with regular expressions (not ElementTree), expands article ranges itself, and also counts the article headings in the plain text.

Per act it compares:
- the number of `<article>` elements;
- the article headings in the text;
- the independently expanded article count;
- the generator's article count;
- the numbered paragraphs.

The result is in `results/recount.json`.

**Article counts agree for all 37 acts.** The first run disagreed for ERV and KAG, and the cause was a generator bug. Ranges with letter suffixes kept only their end points: «Art. 18–18c» became 18 and 18c, «Art. 158a–158e» became 158a and 158e, and «Art. 148k–148m» became 148k and 148m. Fixed; see `CORRECTIONS.md`.

**Paragraph counts.** Apart from the differences below, the generator and the raw XML agree on every act.

| Act | XML | Generated | Why |
|---|---|---|---|
| BV | 596 | 552 | the 44 paragraphs inside the Ziffern of the transitional provisions (Art. 196, 197) sit under `Z<n>/` paths, which the count of top-level paragraphs leaves out |
| BankG | 255 | 260 | Art. 15 «2–3» is two repealed paragraphs, not one. BankG Art. 16 numbers the items of a single unnumbered paragraph 1, 1bis, 2 and 3; the generator gives them top-level paths, so that «Art. 16 Ziff. 1» resolves |
| GwG | 189 | 190 | Art. 28 «3 und 4» is two repealed paragraphs |

**Text against XML.** ERV has 211 headings in the text and 212 elements in the XML. The heading «Art 131b» lacks its full stop in the official XML, so the text count misses it. The generator accepts the missing stop.

**KKV Art. 126z tredecies.** When the KKV was added, its text had one heading more than the XML had distinct article ids. Two causes:
- the generator knew the Latin suffixes only up to «decies», so Art. 126z undecies and 126z duodecies became «126z»;
- the official XML prints Art. 126z tredecies as «<num>Art. 126z</num><heading><sup>tredecies</sup>Wesentliche Mängel</heading>», with the eId of Art. 126z.

The suffixes now run to «vicies», longest first, and a suffix that the XML puts at the start of the heading is moved back into the number (`stranded_suffix` in `tools/generate.py`).

## Independent reading of citations

`tools/recite.py` reads the internal citations from the rendered texts in `sources/`, with its own patterns and no code shared with the generator, and compares, article by article, which articles of the same act are cited. It agrees with the generator on 732 of 854 citing articles; the rest are listed in `results/recite.csv`, to be read, not counted as faults. The witness is cruder than the generator, and most differences are its own. Not in CI, because the generator side needs the cache to regenerate.

Its first run found one generator error. In GwV-FINMA Art. 5 Abs. 1, the generator assigned «die Grundsätze nach den Artikeln 7 und 8» to the GwG, because the list introduction names «des GwG und dieser Verordnung». The articles are the chapter «Grundsätze» of the GwV-FINMA itself. An introduction that also names the act itself no longer decides the act.

## Recall benchmark

`data/benchmark/cases.json` lists defects that the findings record must report and readings it must not report. `tools/check_benchmark.py` (in CI) checks the record against them: 12 cases to report (seven of them first found by another project), 4 to stay silent on («dem dem», «en en», a citation another project misattributed). See `HazardAnalysis.md`.

## Golden numbers

`data/golden.json` records the headline counts of `results/counts.json`: articles, subdivisions, citations, delegations, and findings by family and basis. `tools/check_golden.py` fails when any of them moves, until the change is understood, recorded with `--update` and explained in `CHANGELOG.md`.

`data/golden-examples.json` records the figure of every one-line worked example of the hand-written modules: 236 of them, in 61 modules, the 2027 and 2029 modules included (`tools/golden_examples.py`, in the audit). The kernel already checks each example against its rule. This adds a second lock: a change to a rule and to its example's figure together also changes this file, which says what moved.

## Second readings of findings

Every curated finding (`data/findings.json`) has a recorded second reading in `data/verify/<id>.json`. That reading was made independently of the first:
- it re-reads the cited provisions;
- for proved findings, it checks that the named theorem actually establishes the stated claim.

`tools/findings.py` refuses a curated finding with no second reading, or with a disputed one.

**First round: 47 findings.**

| Outcome | Count | What happened |
|---|---|---|
| confirmed | 19 | – |
| corrected | 26 | summary or site rewritten (`CORRECTIONS.md`) |
| disputed | 2 | withdrawn |

The second reading is by the same kind of reader as the first, not by a lawyer. The findings are observations about the text, not legal advice.

## What is not verified

- That a formal model is the right reading of the statute. The models adopt readings, and each one is stated in its docstring. Theorems prove properties of the model.
- The classification of norm kinds in `SwissLaw/Gen/Norms.lean`. It is mechanical, from the wording, and serves as an index, not as a claim.
- External citations whose act could not be identified (65 of 1,931).
- The list of FINMA's rule-making tasks (`tools/finma_tasks.py`). It is a pattern over the wording; every paragraph it lists is quoted in the views so that it can be judged, but a task worded otherwise («obliegt der FINMA», a passive form not covered) is missed.
- The law of 2027 is the law as Fedlex lists it today. A version not yet in
  force can still be corrected or republished before that date. The index of
  act names (`.cache/sr-index.json`) is that of today plus the two new FINMA
  ordinances: an act repealed by 2027 still counts as known. Which circulars
  are repealed comes from FINMA's announcements, not from a register.
- The ERV and FinfraG of 2029 are built, not published (`tools/consolidate.py`):
  Fedlex lists the versions without text. The ERV applies the paragraphs and
  items AS 2026 207 quotes to the ERV of 2027; the FinfraG removes what AS 2023
  731 added and restores Art. 41 from the version before 2024, on the reading
  that the amendment lapses at the end of 2028. If the Federal Council extends
  it, or the Chancellery consolidates otherwise (marking the lapsed articles as
  repealed instead of removing them), the published text will differ; both
  readings make a citation of Art. 41a–41c fail.
- The reading of FINMA's circulars. Their text comes from PDF by
  `pdftotext`; nine circulars have no margin numbers in the text layer, so
  their citations are located by page. A citation the parser cannot settle
  has a second reading in `data/circulars-notes.json`.
- The document checker (`tools/check_document.py`). It reads German citations
  only, and a document's text as `pdftotext` or the Word XML gives it: a
  citation split by a page break, a table cell or a footnote mark may be
  missed, and an article whose act it cannot tell is counted, not checked.
  That a circular is not in force means that it is not in
  `data/circulars.json`, FINMA's list of circulars in force when it was
  fetched. A citation it does not flag may still cite the wrong provision:
  it checks that the provision exists, not that it says what the document
  claims.
- That a paragraph no FINMA ordinance names is not carried out: FINMA ordinances often rest on provisions without naming them (the KKV-FINMA names only KAG articles), and FINMA also acts by circular, which is outside the collection.
