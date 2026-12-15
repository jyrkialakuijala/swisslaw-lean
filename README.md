<p align="center"><img src="assets/flag-ch.svg" alt="Flag of Switzerland" width="96" height="96"></p>

# SwissLaw — Swiss federal law in Lean 4

> *Unus pro omnibus, omnes pro uno.*

A formalization of Swiss federal law as executable definitions and proved
theorems. It starts with the Federal Constitution (BV, SR 101).

This is an independent project. It is not an official publication of the
Confederation, and the flag above marks only the subject matter. The
authoritative texts are those published on [Fedlex](https://www.fedlex.admin.ch).

## Where this project fits

Several projects now read Swiss law in Lean. Some audit all federal acts for
defects, broadly and in all three languages
([lean-ch-law](https://github.com/swissspidy/lean-ch-law),
[swiss-law-audit](https://github.com/mancap314/swiss-law-audit)). This one goes
deep in a single field instead: financial-market supervision. It covers the
FINMA ordinances and the FINMA circulars (*Rundschreiben*) as well as the acts
and Federal Council ordinances above them. The capital, liquidity and risk rules
are calculators with test vectors, and the circulars' citations are checked
against the law they apply.

That makes it the most practical of these projects for economic and research
institutes to build on: the supervisory rules can be computed, their phase-ins
are dated, and the rules due in 2027 and 2029 sit beside the law in force.
[HazardAnalysis.md](HazardAnalysis.md) sets out what the projects learn from
each other.

Website: <https://jyrkialakuijala.github.io/swisslaw-lean/>: the act explorer
and calculators, the [findings explorer](https://jyrkialakuijala.github.io/swisslaw-lean/findings.html),
views and charts, and the theorem search.

## Building

```
lake build
tools/audit.sh
```

Needs only the Lean toolchain named in `lean-toolchain` (installed through
[elan](https://github.com/leanprover/elan)); there are no dependencies, not
even Mathlib. A full build is dominated by the kernel-checked facts about the generated
structures: about 20 minutes of checking on the reference machine ([VERIFICATION.md](VERIFICATION.md), slow theorems).

`tools/audit.sh` confirms the following:
- there is no `sorry`, `admit` or `native_decide`;
- every theorem depends only on Lean's standard axioms;
- every «…» quotation is in the source texts;
- every quotation is in the text of a step the module's in-force theorems name
  (the law in force, 2027 or 2029: `tools/check_steps.py`), and a module that
  quotes a wording a later step changes formalizes that step too;
- the source texts match their manifest and stay under 10 MB;
- every module is built.

On every push, continuous integration runs these checks and the further ones
in [VERIFICATION.md](VERIFICATION.md): test vectors, the calendar against
Python, the golden numbers and the mutation test. How to regenerate the structural layer from the official sources:
[REPRODUCE.md](REPRODUCE.md).

## Conventions

- **Source text.** The German version is cited, article by article, in the doc
  comment of the definition that formalizes it («…» marks verbatim text).
  The text used is in `sources/`, taken from Fedlex. The XML the structural
  layer is generated from is downloaded to `.cache/` and not committed.
- **Names** are English; cantons use their official two-letter codes.
- **One provision, one definition.** A rule is a `def` returning a `Prop` with
  a `Decidable` instance (so it can be both proved about and evaluated), or a
  plain function. What follows from the rules is a `theorem`.
- **Legal assessments are inputs.** Whether an initiative respects unity of
  subject matter, or an act has a constitutional basis, is a field the caller
  fills in; the model computes what follows.
- **Interpretive choices are flagged** in the doc comment of the definition
  that makes them (search for "read as" and "Reading adopted").
- **Half cantonal votes** are counted in units of one half, so 23
  Standesstimmen are `46`.
- **Time limits** include the last day; a period in months ends on the
  same-numbered day, or the last day of a shorter month.

## Explorer and calculators

[`docs/index.html`](docs/index.html) is a static page with no dependencies. Serve
the folder (`python3 -m http.server -d docs`) or publish it with GitHub Pages
from `/docs`.

- **Explore the acts.** For each of the 41 acts, the page shows its articles
  and their subdivisions, the citations each article makes and receives, and
  the citation faults, with a link to the text on Fedlex. Deep links take the
  form `index.html#FINMAG/59`.
- **Calculators.** Four calculators: the double majority of Art. 142 BV,
  FIDLEG client segment and conduct duties, ERV capital status, and the LCR
  under LiqV.

The calculators in [`docs/calc.js`](docs/calc.js) are transcriptions of the
Lean definitions. To check them, `lake exe vectors` uses the Lean definitions
to compute about 2,000 cases into `docs/data/vectors.json`.
[`tools/check_vectors.mjs`](tools/check_vectors.mjs) then runs the JavaScript
on the same inputs. CI fails if the vectors are stale or if a single case
disagrees.

The JavaScript transcribes the Lean, so the two can share a misreading.
[`tools/check_independent.py`](tools/check_independent.py) recomputes seven
sections of the vectors by other methods:
- 400 random nettings by rank (RVV-FINMA Art. 11–12) against the min-cut
  formula (the least of the longs of the senior ranks plus the shorts of the
  others);
- 400 software assets (ERV Art. 32 Abs. 2bis, 66 Abs. 6) in exact fractions,
  each within a franc;
- every outflow rate of Anhang 2 LiqV (2027) against
  `data/liqv-anhang2-2027.json`, which an agent transcribed from the statute
  without seeing the Lean. All 65 agree; 9.1 and 9.2 share one class, and
  14.1 is a formula.
- 400 popular votes (Art. 142 BV): the cantons and the half cantons are read from
  the text of Art. 1 and Art. 142 Abs. 4 BV, and the majorities are counted in
  exact fractions of a Standesstimme.
- 1 200 capital positions (ERV Art. 42, 42c, 44, Anhang 8): the minimum and the
  buffer of each category, layer by layer, in exact fractions; the buffer
  figures are checked against the annex's text. 600 of the positions sit 1 basis
  point below, at or above a threshold (`capitalEdges`). On these, every
  misreading tried (a minimum of 8,5 %, category 3 read as 4, a T2 buffer
  0,1 point off) changes at least two verdicts.
- 600 random LCR cases against a separate implementation: the Basel standard's formula of two
adjustments (LCR30.46) in exact fractions, where Lean caps category 2a first
and fits 2b into the room left, in whole francs. Lean's HQLA is within 1.94
francs of the exact figure, its net outflow within 0.75, and every verdict
agrees. The cases cover the 15 % cap, the 40 % cap and the 75 % inflow cap,
binding and slack, about half each. The two methods agree because the Basel
formula's third term (15/60 of category 1) never binds once the 40 % cap is
applied.

The generated files are committed, so they must not change between runs when
the law has not changed. `tools/check_determinism.py` runs the pipeline under
two Python hash seeds and compares all 245 files it writes. It found two
outputs that followed a set's iteration order: the act names in
`docs/data/links.json` and the order of the language findings. Both are now
sorted.

Every SR number in the results can be followed without asking Fedlex.
`docs/data/sr-index.json` (`tools/sr_cited.py`) holds the 101 acts the
project's results refer to, each with its SR number, abbreviation, short
title, title and ELI. These are the acts of the project and those its acts,
ordinances and FINMA's circulars cite or rest on, including treaties. The
index of the whole collection stays in the untracked cache.

The inputs are pinned as well. `tools/snapshot.py --pack` packs the cache the
generators read into one reproducible archive: the Fedlex XML of every version
and language, the SR index, FINMA's circulars and the consultation drafts, 313
files, 84 MB packed into 20 MB. `data/snapshot.json` records the sha256 of the
archive and of every file. Unpacked into an empty cache, the snapshot lets
`tools/pipeline.sh` rebuild every generated file without the network, and the
result is identical to a run on the full cache. Once the archive is published
and its URL recorded in `data/snapshot.json`, CI unpacks it, reruns the
pipeline and fails if any generated file differs from the committed one.

[`docs/views.html`](docs/views.html) holds the views:
- the citation graph between the 41 acts;
- a treemap of each act coloured by formal coverage, with a table per act;
- the findings by act, family and basis, as counts or rate per 1 000 subdivisions;
- a word-level diff viewer between consolidated versions, which marks the
  changes that touch formalized provisions;
- an animated timeline of amendments;
- a canton tile cartogram of the double majority, with the 11½ : 11½ tie;
- a diagram of the revision routes of Art. 192–195 BV;
- FINMA's rule-making tasks, the FINMA ordinances and circulars that name them,
  and the citations in the circulars that do not resolve (see
  below);
- the law on 1 January 2027: what the versions already published change (see
  below).

[`docs/findings.html`](docs/findings.html) walks through the findings one at a
time, most severe first: filter by act, family, basis and severity, or
search. Each finding links to its provision's timeline and the article's last
change in the views (`views.html#timeline/BankV:42b:1`,
`views.html#diffs/BankV:42b`). Severity comes from a short table of rules in `tools/explore.py`.
«High» means the finding can change a legal result: a contradiction, a
gap, a citation that leads to the wrong provision, or language versions
that differ on a number. «Medium» means the text misleads but a careful
reader gets the result right. «Low» covers editorial slips and spent
deadlines. Each finding names the rule that ranked it. A finding that a
version already published for a later date fixes is marked closed and listed
last (`tools/closed.py`): the words it quotes are gone there, or the
language versions now agree. It stays in the record, since it is true of the
text in force. «True on» keeps the findings that were true of the law on a
given day. Two conditions apply: the cited provision already had its present
wording (from the latest amendment of it or of a provision containing it, per
the amendment notes, but never before the act's entry into force), and no
version in force by then had closed the finding. The date is that of the
wording, not of the cited target, so a citation that failed only when its
target was repealed counts from the citing words. Of the 271 findings, 55
hold on 1 January 2010, 197 on 1 January 2020 and 257 today. In 2027 there are
260: 14 concern only the text of 2027, and 11 are closed by it.

![Findings true of the law on 1 January of each year](docs/media/findings-years.png)

Each
finding shows the
cited article with the subdivision marked, the Lean theorem as written with a
link to its line, the detector for mechanical ones, and the second reading.
The keys <kbd>j</kbd> and <kbd>k</kbd> step through the list, and every
finding has its own link. `tools/explore.py` builds its data and fails if a
finding's article or theorem cannot be found.

[`docs/api.html`](docs/api.html) searches every theorem and definition.
[`docs/media/amendments.mp4`](docs/media/amendments.mp4) is a short video of
the amendments year by year. It is rendered from the data by `tools/video.py`
and can be reproduced frame for frame.

## Scope & Limitations

This Lean formalization is designed to verify the **structural integrity**,
**internal cross-references**, and **explicit logical or mathematical rules**
encoded in the statutory model.

It is a formal verification tool, not a legal reasoning engine. Specifically,
it does not account for:

* **Judicial interpretation** and discretionary judgment
* **Statutory ambiguity** or open-textured legal standards, such as good faith
  (*Treu und Glauben*, Art. 2 ZGB), "important reasons" (*wichtige Gründe*) or
  proportionality, whose concrete meaning comes from case law
* **Factual disputes** and evidentiary weighing
* **Case law and judicial gap-filling** (*Lückenfüllung*). Switzerland has no
  binding precedent, but rulings of the Federal Supreme Court (BGE) are
  followed in practice, and Art. 1 Abs. 2–3 ZGB directs the judge to fill gaps
  in the law by the rule they would make as legislator, guided by established
  doctrine and case law. Where a definition here adopts one reading of a
  provision, its doc comment says so.

### FINMA's own rules

All 17 FINMA ordinances in force in the federal collection are included:
- on banks and securities firms: the OffV-FINMA (disclosure), HBEV-FINMA
  (trading and banking book, eligible capital), LROV-FINMA (leverage ratio,
  operational risks), KreV-FINMA (credit risks), MarV-FINMA (market risks),
  InsV-FINMA (insolvency), RelV-FINMA (accounting) and ABV-FINMA (foreign
  banks);
- the GwV-FINMA, KKV-FINMA, FINIV-FINMA, FinfraV-FINMA and AVO-FINMA
  (insurance);
- on supervision itself: the audit ordinance and the ordinance on processing
  personal data in supervision;
- on FINMA as an employer: the staff ordinance (approved by the Federal
  Council) and the ordinance on staff data.

The Federal Council ordinances above them (KKV, FINIV) and FINMA's framework
(the ordinance to the FINMAG, FINMA-GebV, FINMA-PV, AOV) are included too. «FINMAG-V», «FINMA-PersV», «APV-FINMA», «DatV-FINMA» and
«PDV-FINMA» are this project's labels for ordinances without an official
abbreviation. The RVV-FINMA (risk diversification) and LiqV-FINMA (liquidity)
come into force on 1 January 2027; they are checked with the law of that date
(«The law on 1 January 2027» below). The pension regulation of FINMA's staff is
in the collection only by reference, as a PDF.

FINMA's circulars (*Rundschreiben*) are not law and not in the federal
collection. Their text is not included; their legal bases and citations are
(see «FINMA's tasks and circulars» below).

## Use alongside internal protocols

Organizations subject to Swiss law translate statutes into their own internal
rules: directives, procedures, checklists, onboarding flows, approval matrices
and control frameworks. Today the link between an internal rule and the
provision it implements is usually a citation in a document. A Lean model of
the law can make that link checkable.

**Checking the citations in a document, today**

```sh
python3 -I tools/check_document.py weisung.pdf richtlinie.docx kontrollen.xlsx notiz.md
```

reads PDF (a page without a text layer is named; `--ocr` reads it with
tesseract where that is installed, untested here since it is not), Word (body
and footnotes), PowerPoint (slides and speaker notes,
«Folie 3»), Excel (every text cell, «Kontrollen!B7»: an approval matrix or a
control framework), HTML (one unit per block element: an
intranet page or an exported wiki), Markdown (link targets, code marks,
emphasis and table pipes removed) and text files, finds every citation of
a provision («Art. 42b Abs. 1 BankV», «Artikel 3 des Geldwäschereigesetzes»,
«GwG Art. 4») and of a FINMA circular («FINMA-RS 2015/2»), and checks each
against the acts of this project, as in force and as on 1 January 2027 and
1 January 2029. French and Italian citations («art. 5 al. 2 let. a LBA», «art. 3 cpv. 1
LBCR») are read too: the tool takes the French and Italian abbreviations from
the titles of the Fedlex texts (62, for all acts but five FINMA ordinances that
have none) and rewrites each citation in German form before checking it.
English citations («Art. 5 para. 2 let. a AMLA», «Articles 3 and 4 of the
BankA») are read the same way, with the short titles of Fedlex's English
translations ([data/english-abbreviations.json](data/english-abbreviations.json):
19 from Fedlex's metadata, four from the translations themselves).
It lists each citation that needs a look:

| Finding | Meaning |
|---|---|
| fails now | the article or subdivision does not exist or is repealed; with the last cached version in which it resolved |
| fails 2027 / 2029 | resolves today, not on 1 January 2027 or 2029 (the first date is given) |
| reworded 2027 / 2029 | resolves throughout, but the wording changes (the first date is given) |
| not yet in force | an act adopted but not yet in force (RVV-FINMA, LiqV-FINMA) |
| paragraph omitted | «Art. 2 Bst. e» where the letter sits in Abs. 1: imprecise, not failing |
| quote differs | a quotation right next to the citation («Art. 6 Abs. 1 GwG lautet: «…»», «„…“ (Art. 6 GwG)») is not the text in force; it names the version whose text it is, if a cached one is; fragments around «…» are checked one by one |
| earlier act | «der Bankenverordnung vom 17. Mai 1972»: an earlier act of the name |
| unknown act | an abbreviation of no act in force («Art. 15 BEHG») |
| circular | a FINMA circular not in force, or repealed on 1 January 2027; for a margin number of 2013/7, 2015/2 or 2019/1 («FINMA-RS 2015/2 Rz 104–110»), the articles of the ordinance that take it over, and for one FINMA's table leaves out, the provision of 2027 that holds most of its words (`results/concordance.csv`) |

Besides the usual forms the parser reads:
- an SR number in place of the abbreviation («Art. 42b Abs. 1 SR 952.02»,
  «SR 952.06, Art. 14», «Art. 3 der Verordnung (SR 952.02)»);
- a link to an article on Fedlex («…/eli/cc/2014/273/de#art_42_b» is
  Art. 42b BankV);
- «aArt.» (the former text, reported and not checked) and «nArt.» (the new
  text, checked against the versions ahead).

Citations of acts outside the project are counted, with a closing line of
which acts they are (OR (SR 220) ×1, …).

A folder is read whole, recursively, with a line per document at the end:
its citations, how many need a look, and the worst severity. The exit status is
that worst severity: 3 high (fails now, unknown act, a quotation that is not
the text, a circular not in force, a provision that did not exist on the
document's date), 2 medium (fails ahead, earlier act, not yet in force,
reworded since the document's date), 1 low, 0 none. `--fail-on medium` lets
low ones pass. `--date 2021-06-01` checks each citation against the version in
force on the document's own date as well. «Art. 42b Abs. 1 BankV» in a
document of 2021 cites a provision that did not exist then, and a provision
reworded since is flagged for review. `--config FILE` takes these settings
from JSON, with an ignore list (`{"ignore": [{"finding": "rewordedThen",
"act": "BankV"}]}`).

For more than one document the report closes with the provisions the set
relies on most and, for each step ahead, which documents it affects and how.
`--state FILE` keeps what a run found in FILE, outside the repository. The next
run with it says whether Fedlex lists a new step or a new act ahead, and which
findings are new or gone. Run it after each `tools/upcoming.py` to see what a
new step does to a document set.

`tools/doc_score.py` measures the checker on three invented documents in
`data/document-labelled/` (`results/doc-score.csv`). An agent wrote them and
labelled each of their 81 citations: ok, fails now, fails ahead, reworded
ahead, not yet in force, or no act. The agent read only the statute texts,
never the checker. The checker agrees on every label and date (precision and
recall 1.00 on «needs a look»). The labels come from the same comparison of
texts the checker makes, and the agent left out cases it was unsure of (empty
headings without a repeal marker, a full stop turned into a semicolon). So the
set shows that the checker reads ordinary citations right; it does not show how
it fares on hard ones.

The self-test includes a fuzz test of the parser: 400 lines of random
citation pieces, with a fixed seed (`tools/rng.py`, xoshiro256** seeded
through splitmix64), run through the whole check. Nothing may raise, and every
finding must be a known one at a real line. Five other seeds, 7500 lines, also
raised nothing.

With `--html FILE` it writes the report as one page, each provision linked to
its article on Fedlex. With `--annotate DIR` the tool writes a copy of each Word and PDF document into
DIR (never inside the repository). In Word each finding becomes a comment on the
paragraph that cites; a footnote's finding goes on the paragraph that holds the
footnote's mark. In a PDF each finding becomes a note in the margin of its page.

A failing citation comes with a suggestion where the words it cited still
stand somewhere. The suggestion is the subdivision, in the act or in an act new
on that date, whose wording is closest to the cited one (the matcher of
`tools/moves.py`, at least 0.7). For example, «Art. 71b Bst. d ERV» fails on
1 January 2027, and its wording is then in Art. 71b Abs. 1 Bst. d.

The documents and the results stay on the machine where it runs: nothing is
sent anywhere, and `--csv`/`--json` refuse a path inside the repository.
Citations of acts outside the project's set are counted, not checked; only
German citations are read. Run over FINMA's 32 circulars, it reports the
same failing and imprecise citations as `tools/circulars.py`. It also finds
18 citations, in 8 circulars, of circulars no longer in force: FINMA-RS 2017/7
nine times, 2013/3 «Prüfwesen» (repealed at the end of 2024) five times, and
2008/3, 2008/21, 2013/1 and 2015/1 once each. Eleven are in 2015/2 and 2019/1,
which are repealed on 1 January 2027. Notes of history («vormals FINMA-RS
08/23», «wird … aufgehoben») are not counted. The invented example in
`data/document-example/` is its regression test (`--selftest`).

**What becomes possible**

* **Protocols as formal refinements.** An internal procedure can be written in
  Lean against the same types as the law it implements, and a theorem can
  state that following the procedure satisfies the legal rule. For example,
  every outcome the procedure allows is one the provision permits, or every
  case the provision requires to be handled has a branch in the procedure.
  Gaps, where a legal case no branch reaches, and over-reach, where the
  procedure demands what the law does not, show up as failed proofs rather
  than audit findings.
* **Thresholds and deadlines from one source.** Amounts, percentages and time
  limits live once, in the formalized provision, with its citation. Internal
  rules that use them refer to that definition instead of copying the number.
  When an ordinance adjusts a threshold, every dependent rule and test is
  rebuilt against the new value.
* **Change impact.** The model is pinned to a dated consolidated version of
  each act. When Fedlex publishes a new version, the structural diff and the
  proofs that stop checking show which provisions changed and which internal
  rules depend on them.
* **Consistency between internal rules.** Separate policies written by
  different teams can be checked against each other, for example that two
  classifications of the same person or transaction cannot contradict each
  other, or that an escalation path always ends at a body competent to decide.
* **Executable checks with a proof behind them.** The decidable definitions
  can be run as calculators and validators, such as on a form, in a workflow
  or in a batch job. The same definitions carry the theorems, so the code that
  runs is the code that was proved.
* **Test vectors for other systems.** Worked cases generated from the model can
  serve as acceptance tests for systems not written in Lean, so that their
  behaviour is compared case by case with the formal reading of the law.
* **Traceable reasoning for review.** Each rule cites its article, paragraph
  and letter, and quotes the official German text. A reviewer, auditor or
  supervisor can follow every result back to the provision it rests on, and
  see the reading adopted where the text admits more than one.
* **Explaining the rules.** Interactive pages, decision diagrams and worked
  examples generated from the same definitions can be used in training,
  documentation and client communication, without drifting from the model.

**What it does not do**

The limits above apply in full. The model checks the consequences of the
facts and assessments it is given; it does not establish the facts, weigh
evidence or make the assessments that open-textured provisions call for (for
example whether conduct is in good faith, or whether a measure is
proportionate). It does not replace legal advice, the judgment of the
responsible persons, or the decisions of supervisory authorities and courts.
A proof that a procedure refines the model shows conformity with this reading
of the text, not with the law as a court would apply it.

## Mottos

*Unus pro omnibus, omnes pro uno* ("one for all, all for one") is the
traditional, uncodified motto of Switzerland, inscribed in the dome of the
Federal Palace in Bern. It has no legal force, but it echoes the preamble of
the Federal Constitution: «dass die Stärke des Volkes sich misst am Wohl der
Schwachen».

Four maxims of Swiss legal doctrine describe what this project can and cannot
capture:

* *Lex specialis derogat legi generali*: the specific rule prevails over the
  general one. Precedence between rules is structure, and structure can be
  formalized (see the override edges planned for the rules layer).
* *In dubio pro libertate*: in doubt, in favour of liberty. Restrictions need a
  basis in law (Art. 5 Abs. 1 and Art. 36 Abs. 1 BV), so a model that finds no
  rule finds no restriction.
* *Pacta sunt servanda* and *bona fides*: agreements are to be kept, and state
  bodies and private persons act in good faith (Art. 5 Abs. 3 and 4 BV,
  Art. 2 ZGB). Good faith is an open-textured standard, left to the people
  applying the law.
* *Iura novit curia*: the court knows the law. The rules are written down here;
  their interpretation stays with the courts.

## Three layers

1. **Structure** (`SwissLaw/Gen/<Act>.lean`). These files are generated by
   `tools/generate.py` from the official Akoma Ntoso XML on Fedlex.
   - Each act is a Lean value: every article, every paragraph (Absatz),
     letter (Buchstabe) and number (Ziffer) below it, and its status (in
     force or repealed).
   - Its annexes too, each with its numbered points, so that a module can
     prove «Anhang 2 Ziff. 14.1 LiqV» in force: `allInForce [("Anhang 2",
     "14.1")]`. The points are the numbers of the annex's items and levels and
     the leading numbers of its table cells and paragraphs. A list that
     continues after a sentence is read through. «2. Erfolgsrechnung» in
     KKV-FINMA Anhang 2, a paragraph after points 1.1–1.14, is point 2. The
     parts B and C of LiqV Anhang 1a follow the points of part A as
     paragraphs (`PathCheck.continued_lists`). An annex Fedlex publishes as a
     separate document (KKV, LROV-FINMA) is listed without points.
   - The rate tables of LiqV Anhänge 2–5 (outflow and inflow rates, ASF and
     RSF factors) are typed data, `SwissLaw/Gen/AnnexTables.lean` from
     `tools/annex_tables.py`: per row its Ziffer, words and rate, in force and
     of 2027. The kernel checks that every row is a point of the annex, and
     that no rate changes in 2027 (the words of six rows do). Against them
     (`LiqV.AnnexCheck`) it checks the rates the modules type by hand: every
     outflow and inflow class of `LiqV.Lcr` has the rate of its row (or one
     its words state), every rated row belongs to a class, and the NSFR factor
     tables of `LiqV.Nsfr` are Anhänge 4 and 5 row for row.
   - Every citation of the same act found in the words («Artikel 126 Absatz
     3») is a value carrying the position of its target.
   - Per act, the kernel checks:
     - `ref_faults`: exactly these citations fail;
     - `ids_nodup`: no article designation is used twice;
     - `subs_distinct`: no subdivision designation is used twice within an
       article.
   - `SwissLaw/Gen/AnnexRefs.lean` (from `tools/annex_refs.py`) checks the
     181 citations of annex points («Anhang 3 Ziffer 3.1», «Anhang 1 Ziffer 7
     ERV») in the articles and annexes, against the annexes of the act cited.
     One fails: OffV-FINMA Anhang 2 cites «Anhang 2 Ziffern 1.1.1 und 2.1.12
     LiqV»; LiqV Anhang 2 has no Ziff. 2.1.12. The French text reads «2.1.1»,
     the stable deposits of small businesses; the Italian has «2.1.12» too.
   - `SwissLaw/Gen/BaselRefs.lean` (from `tools/basel_refs.py`) checks the 294
     citations of sections of the Basel standards («Ziffer 30.28 LEX»,
     «Ziffern 30.21, 30.26 und 30.30 des Basler Mindeststandards zur
     Kapitaldefinition (CAP)») in the acts in force and the law ahead against
     a registry of the Basel Framework (`data/basel-registry.json`: 14
     standards, 123 chapters, 3438 paragraphs, read from the consolidated PDF
     of bis.org). All resolve.
   - `SwissLaw/Gen/ForeignRefs.lean` (from `tools/foreign_refs.py`) treats
     citations of law that is not Swiss federal law as a class of their own:
     166 in 25 acts. These are numbered EU instruments («Verordnung (EU)
     Nr. 1286/2014»), EU or EEA law as a whole, treaties, the law of another
     state («nach ausländischem Recht»), and international standard setters
     (the Basel Committee, the FSB, the FATF). Five dated treaties resolve to
     their SR 0.x number. «Genfer Abkommen vom 12. August 1949» names four
     treaties and is left unresolved. The kernel proves that none of the
     citations is taken for a domestic act.
   - `SwissLaw/Gen/DefinedTerms.lean` (from `tools/defined_terms.py`) lists
     595 terms defined in 41 acts. They come from «Begriffe» articles (67),
     short forms in parentheses (440), «Als … gilt» (86) and «im Folgenden»
     (2), each with its uses in the act and in its ordinances. 213 terms are
     used nowhere else. 27 short forms are used in an article before the one
     that introduces them. For example, KAG uses «KmGK» from Art. 9 but
     introduces it only in Art. 98, and FinfraV-FINMA uses «Offenlegungsstelle»
     from Art. 18 but introduces it in Art. 27.
   - `SwissLaw/Gen/TermPairs.lean` (from `tools/term_pairs.py`) pairs 456 of
     these terms with their French and Italian equivalents, read from the
     same site of the other language versions. It lists the German terms
     rendered in more than one way across the acts. Most variants are
     different concepts sharing a German word («Meldestelle»: the money
     laundering reporting office in GwG, a disclosure office in
     FinfraV-FINMA) or loose glosses. One is a real inconsistency. KAG
     introduces «KmGK» as «SCmPC» in French, and KKV, GwG and InsV-FINMA
     use that form. APV-FINMA's French still writes «SCPC», the name before
     the 2016 renaming, at three sites, while its German and Italian use the
     new forms. GwV-FINMA keeps the old names in all three languages, each
     with a footnote giving the new one.
   - `SwissLaw/Gen/CouncilTasks.lean` (from `tools/council_tasks.py`) does
     for the Federal Council what `FinmaTasks` does for FINMA. The federal
     acts give the Council rules to make in 131 clauses: 92 tasks («Der
     Bundesrat regelt …») and 39 powers («kann … vorsehen»). For 108 of them,
     a Federal Council ordinance of the project names the article as its
     basis. 14 tasks are named by none. Four are in StGB, whose ordinances
     are outside the project. The others are carried out without the basis
     being named. For example, KKV Art. 54 sets the SICAV minimum deposit
     that KAG Art. 37 Abs. 2 asks for, but has no basis line. Others are
     carried out outside the project (GwG Art. 23 Abs. 7).
   - `SwissLaw/Gen/SameText.lean` (from `tools/same_text.py`) finds 80
     wordings that recur word for word in two or more acts, at 201 sites.
     Examples are the penal provisions shared by BankG, FINIG, FinfraG and
     FINMAG, the group definitions of BankG, FINIG and FinfraG, and the
     organisational rules FINIV shares with KKV. It also lists 114 pairs that
     are at least 90 % alike without being equal: copies adapted to their
     act, or left behind by an amendment to one of them.
   - `SwissLaw/Gen/Corrections.lean` (from `tools/corrections.py`) records the
     21 editorial corrections (Berichtigungen) that the footnotes of the acts
     in force note, in 11 acts. Each comes with its day, AS reference, who
     corrected and the languages it concerns. 9 are by the Drafting Committee
     of the Federal Assembly (Art. 58 ParlG, earlier Art. 33 GVG). 6 concern
     only the French or Italian text. The annexes of the FINMA ordinances have
     had six corrections since 2025. The kernel checks that every correction
     stands at a subdivision or annex of its act.
   - `SwissLaw/Gen/Historical.lean` (from `tools/historical.py`) checks the
     20 citations of the law as it was. Transitional provisions in FIDLEV,
     FINIV, AOV and KKV cite «KAG in der Fassung vom 1. März 2013» or
     «KKV-FINMA in der Fassung vom 1. Januar 2015», and ABV-FINMA cites the
     repealed Bankenverordnung of 17 May 1972. Each is read against the text it
     names. That is the version in force from that day, or, for a day an
     amendment was adopted, from the day the amendment took effect. A repealed
     act is taken in its last consolidated version. Fedlex publishes no XML
     for most of these versions, so `tools/pdf_structure.py` reads their PDF/A.
     It uses the word boxes, since paragraph numbers are raised figures and
     footnote markers are smaller ones. On the acts in force it finds all
     articles of BankV and FINIG, 188 of 191 in KAG, and 99 % of their
     subdivisions. The six texts become structures in
     `SwissLaw/Gen/Historical/`, and the kernel proves that all 29 provisions
     cited are in force in the text named.
   - `SwissLaw/Gen/Moves.lean` (from `tools/moves.py`) follows provisions
     that moved. Swiss amendments rarely renumber: no article of the
     project's acts has moved between two consolidations since 2020.
     `tools/compare.py` checks every step and would report one as `moved`.
     Provisions do move when an act is replaced. Matching paragraph by
     paragraph, 45 of the 157 paragraphs of the Bankenverordnung of 1972
     reappear in that of 2014. Art. 7 was split into Art. 9 and 10, and
     Art. 5 Abs. 2, which ABV-FINMA still cites, is Art. 19 Abs. 2 now. The
     kernel checks every pair against the two structures.
   - `tools/thresholds.py` (→ `results/thresholds.csv`) checks scales of
     amounts: sibling items that each bound the same amount in francs, such
     as the base levies by gross income. At every boundary exactly one band
     should apply. Of 19 scales, in force and from 2027, all meet but one,
     repeated in three letters of FINMA-GebV Art. 20 Abs. 1. There «zwischen 5
     Millionen und 50 Millionen Franken» stands between «mindestens 50
     Millionen» and «weniger als 5 Millionen», and only a half-open reading of
     «zwischen» gives every income one band
     (`SwissLaw.FINMAG.FeeSchedule.fund_only_halfOpen`).
   - `SwissLaw/Gen/Amendments.lean` (from `tools/amendments.py`) reads every
     amendment footnote in full: 2432 changes, one per change even where a
     footnote records several. Each comes with its kind, which includes terms
     replaced throughout and restated penalties. It also has the part of the
     subdivision concerned and the provision of the amending instrument. The
     instrument is recorded with its adoption day, short title and entry into
     force, together with every AS and BBl reference. The kernel proves that
     each of the 238 AS references has one adoption day wherever a footnote
     cites it, and that no instrument appears in an AS volume older than its
     adoption. Exactly three changes take effect before their adoption: the
     FINMA-GebV amendment of 25 March 2009 applies retroactively from
     1 January 2009.
   - Each article's marginal note (Sachüberschrift) is part of its structure
     (`Article.heading`): 2902 of the 3847 articles have one. The others
     stand under a section heading that names their subject.
     `SwissLaw/Gen/Headings.lean` (from `tools/headings.py`) sets the French
     and Italian notes beside the German one. The kernel proves for every act
     that the three texts give a marginal note to the same articles.
   - `SwissLaw/Gen/AnnexArticleRefs.lean` (from `tools/annex_articles.py`)
     reads the citations of articles in the annexes. The tables of the
     capital, liquidity and disclosure ordinances cite the articles they
     implement, and the fee tariff cites the provisions each fee applies to.
     That gives 453 citations in the annexes of 27 acts, into 31 acts of the
     project; 49 more cite acts outside it. A citation with no act named, or
     a bare parenthetical in a table, cites the annex's own act. The kernel
     proves that every one names a provision in force. One range is written
     with the Italian «a» in the German text: BankV Anhang 1 Ziff. 22,
     «Artikeln 734, 734a a 734f OR».
   - `SwissLaw/Gen/CrossRefs.lean` (from `tools/enrich.py`) does the same for
     citations of *other* acts. An act is identified by its abbreviation,
     short title or date against an index of the whole collection in force.
     The file also checks the delegation norms that each ordinance's
     preamble names.
2. **Rules** (`SwissLaw/Kernel/Norm.lean`, `SwissLaw/Gen/Norms.lean`, from
   `tools/norms.py`).
   - Each article a formal model cites is broken into one rule per
     subdivision in force. The kind of each rule (duty, prohibition,
     permission, power, …) is classified mechanically from the wording. Each
     rule carries its own words and the modules that model it.
   - A theorem per act proves the coverage: every subdivision in force of
     these articles has exactly one entry.
   - Overrides that the text states in set phrases («bleibt vorbehalten»,
     «abweichend von», «sinngemäss») are checked against the structure.
3. **Meaning** (written by hand). Provisions as executable definitions with
   proved consequences: majorities, quorums, time limits, capital ratios,
   classifications, penalties.
   - Each module proves, against the generated structure, that every
     provision it formalizes exists and is in force.
   - Each quotation is checked word for word against `sources/`.

A structural theorem proves a statement about the text as it was read. It does
not prove that the reading is right: the generator and its citation recognizer
are code, checked by tests rather than proofs. An independent recount
([VERIFICATION.md](VERIFICATION.md)) found one bug in them, and an
independent reading of the citations (`tools/recite.py`) another; both are
fixed ([CORRECTIONS.md](CORRECTIONS.md)). A benchmark of defects the findings
must report and readings they must not (`data/benchmark/`) runs in CI.

## Findings

Every observation about the text is a `Finding` (`SwissLaw/Kernel/Faults.lean`,
all in `SwissLaw/Gen/Findings.lean`).

- **Families:** reference, numbering, wording, logic, outdated.
- **Bases:**
  - *proved*: the finding carries the Lean theorem that establishes it;
  - *mechanical*: found by a detector;
  - *reading*: rests on an interpretation.
- **Counting:** the bases are never added into one number.
- **Second reading:** every curated finding has a recorded second reading in
  `data/verify/`. That reading corrected 26 of the first 47 and withdrew 2.
  The pipeline refuses a curated finding without one; of the 63 now, 36 were
  confirmed and 27 corrected.
- **Readings adopted:** where a module had to choose between readings of a
  provision, its doc comment says so: «Reading adopted [ERV Art. 22 Abs. 1
  Bst. a]: …». The bracket names the provision whose wording is ambiguous, and
  the pipeline stops at a note without one. `tools/readings.py` takes each of
  the 102 notes (59 modules) as a finding of ambiguity: family wording, id
  `…-adopted-…`, severity medium. They are collected, not judged again; the
  register keeps a review field for a reader who works from the source.
- **Corrections to propose:** [results/proposals.md](results/proposals.md)
  lists the open wording, reference and numbering findings by the body that
  can correct them (`tools/proposals.py`). Errors only in the XML go to
  Fedlex: 21 of them, where the official PDF writes the word whole or
  hyphenates only at a line end. The rest go to the issuer: 21 to the Federal
  Assembly, 29 to the Federal Council, 15 to FINMA. Each has its SR number,
  version, provision and finding id.

![Findings by act, family and basis](docs/media/findings.png)

Some findings, with the theorem that proves each:

- **FINMAG.** Art. 59 Abs. 1 and 61 Abs. 2 cite an Art. 58 that has had
  only one paragraph since 2018 (`Gen.FINMAG.ref_faults`).
- **FINIG Art. 75 and GwV Art. 1.**
  - FINIG Art. 75 Abs. 4 Bst. e and Abs. 5 cite FINMAG Art. 15 Abs. 2
    Bst. a, which is repealed.
  - GwV Art. 1 Bst. ater Ziff. 2 cites «Artikel 2 Absatz 3quater GwG», which
    does not exist in the GwG in force.

  Both are proved in `Gen.CrossRefs`.
- **BV Art. 139b Abs. 3.** When the two sums of percentage shares are equal,
  the tie-break rule does not decide (`BV.Logic.tieBreak_can_tie`).
- **GwV-FINMA, at exactly CHF 15 000 of cash business.** Identification and a
  declaration on the assets are required, but no declaration on the
  controlling persons (`GwG.cash_15000_gap`).
- **FinfraG Art. 120 and 135.** Exactly 33⅓ % must be disclosed but triggers
  no mandatory offer (`FinfraG.Holdings.exact_third_disclosed_no_offer`).
- **FINIG Art. 6.** The licence cascade has no top element
  (`FINIG.Licence.no_top`).

- **FINMA ordinances and the ordinances under them.**
  - FINMA-GebV Art. 3 Abs. 1 Bst. a and abis cite FINMAG Art. 15 Abs. 2
    Bst. a for the banks' supervisory area; that letter is repealed.
  - FINIV Art. 90 applies «Artikel 24 BankG» to fund management companies
    and securities firms; BankG Art. 24 has been repealed since 2023 at the
    latest.
  - ABV-FINMA Art. 2 Abs. 3 cites BankG Art. 23sexies, repealed; its
    Art. 1 defines «BankV» as the Bankenverordnung of 17 May 1972, which
    the BankV of 30 April 2014 replaced.

  The first three are proved in `Gen.CrossRefs`; the last is mechanical.

All findings: [results/findings.csv](results/findings.csv), one by one in the
[findings explorer](https://jyrkialakuijala.github.io/swisslaw-lean/findings.html),
and as charts in [docs/views.html](docs/views.html#findings).

## Coverage

### Structure

Consolidated versions as listed by Fedlex on 9 December 2026. The data is in
[docs/data/structure.json](docs/data/structure.json) and in a SQLite database,
[results/swisslaw.sqlite](results/swisslaw.sqlite); see
[results/SCHEMA.md](results/SCHEMA.md).

| Act | SR | Version | Articles | Subdivisions | Internal citations | Failing | Citations of other acts | into the 41 acts |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| BV | 101 | 2026-03-08 | 232 | 834 | 40 | 0 | 4 | 0 |
| FINMAG | 956.1 | 2025-04-01 | 82 | 321 | 40 | 2 | 28 | 10 |
| BankG | 952.0 | 2026-10-01 | 117 | 433 | 58 | 0 | 66 | 3 |
| BankV | 952.02 | 2025-01-01 | 101 | 416 | 46 | 0 | 126 | 110 |
| ERV | 952.03 | 2025-01-24 | 232 | 1,078 | 319 | 0 | 44 | 24 |
| LiqV | 952.06 | 2025-01-01 | 68 | 295 | 52 | 0 | 17 | 15 |
| GwG | 955.0 | 2026-10-01 | 72 | 376 | 105 | 0 | 88 | 23 |
| GwV | 955.01 | 2026-10-01 | 39 | 224 | 19 | 0 | 86 | 63 |
| GwV-FINMA | 955.033.0 | 2023-01-01 | 88 | 367 | 64 | 0 | 68 | 63 |
| FINIG | 954.1 | 2026-10-01 | 78 | 244 | 31 | 0 | 37 | 31 |
| FIDLEG | 950.1 | 2026-10-01 | 96 | 415 | 72 | 0 | 28 | 20 |
| FIDLEV | 950.11 | 2022-01-01 | 112 | 471 | 13 | 0 | 117 | 100 |
| KAG | 951.31 | 2026-10-01 | 191 | 565 | 131 | 0 | 65 | 34 |
| FinfraG | 958.1 | 2024-02-01 | 175 | 740 | 121 | 0 | 44 | 27 |
| FinfraV | 958.11 | 2025-01-01 | 153 | 781 | 76 | 0 | 139 | 130 |
| KKV | 951.311 | 2025-11-25 | 231 | 923 | 134 | 0 | 137 | 107 |
| KKV-FINMA | 951.312 | 2021-01-01 | 122 | 520 | 59 | 0 | 62 | 50 |
| FINIV | 954.11 | 2025-01-01 | 97 | 539 | 19 | 0 | 217 | 194 |
| FINIV-FINMA | 954.111 | 2021-01-01 | 27 | 100 | 4 | 0 | 18 | 16 |
| RelV-FINMA | 952.024.1 | 2020-01-01 | 99 | 306 | 91 | 0 | 9 | 8 |
| ABV-FINMA | 952.111 | 2015-01-01 | 19 | 47 | 0 | 0 | 10 | 8 |
| FinfraV-FINMA | 958.111 | 2023-02-01 | 53 | 239 | 52 | 0 | 59 | 58 |
| FINMAG-V | 956.11 | 2020-02-01 | 17 | 55 | 10 | 0 | 10 | 9 |
| FINMA-GebV | 956.122 | 2024-03-01 | 51 | 176 | 7 | 0 | 36 | 27 |
| FINMA-PV | 956.161 | 2015-01-01 | 17 | 34 | 0 | 0 | 7 | 2 |
| AOV | 956.134 | 2020-01-01 | 17 | 72 | 2 | 0 | 21 | 13 |
| FINMA-PersV | 956.121 | 2015-07-01 | 51 | 152 | 19 | 0 | 2 | 0 |
| OffV-FINMA | 952.022.2 | 2026-09-24 | 18 | 80 | 3 | 0 | 16 | 16 |
| HBEV-FINMA | 952.031.11 | 2025-01-01 | 58 | 185 | 14 | 0 | 54 | 51 |
| LROV-FINMA | 952.033.11 | 2025-01-01 | 31 | 201 | 32 | 0 | 24 | 21 |
| KreV-FINMA | 952.033.21 | 2026-10-05 | 157 | 649 | 106 | 0 | 58 | 53 |
| MarV-FINMA | 952.033.41 | 2025-01-01 | 65 | 301 | 42 | 0 | 45 | 44 |
| InsV-FINMA | 952.05 | 2025-10-01 | 50 | 214 | 24 | 0 | 90 | 39 |
| APV-FINMA | 956.161.1 | 2025-04-04 | 52 | 186 | 6 | 0 | 20 | 11 |
| DatV-FINMA | 956.124 | 2023-09-01 | 15 | 62 | 0 | 0 | 2 | 1 |
| PDV-FINMA | 956.126 | 2021-10-01 | 26 | 49 | 0 | 0 | 1 | 0 |
| AVO-FINMA | 961.011.1 | 2024-09-01 | 99 | 437 | 31 | 0 | 74 | 2 |
| PfG | 211.423.4 | 2023-01-01 | 55 | 67 | 15 | 0 | 13 | 7 |
| PfV | 211.423.41 | 2025-01-01 | 30 | 128 | 1 | 0 | 19 | 1 |
| BEG | 957.1 | 2026-10-01 | 40 | 166 | 12 | 0 | 15 | 5 |
| StGB | 311.0 | 2026-11-01 | 514 | 1,289 | 512 | 3 | 115 | 3 |
| **All** | | | **3,847** | **14,737** | **2,384** | **5** | **2,092** | **1,483** |

The other-act citations break down as follows:

| Citations of other acts | Count |
| --- | ---: |
| all | 2,092 |
| act identified | 1,988 |
| into the 41 acts, checked in `Gen.CrossRefs` | 1,483 |

The ordinances name 1,388 delegation norms in their preambles and basis
lines. Six do not resolve: the KKV basis lines of Art. 36, 40, 85 and 133
cite KAG provisions repealed or reworded before 2020, and the KKV-FINMA
ingress cites an Art. 128 Abs. 2 KAG that does not exist.

### Rules

![Subdivisions in force read by a formal model](docs/media/coverage.png)

### Meaning

| Module | Provisions |
| --- | --- |
| `SwissLaw.Basic`, `SwissLaw.Money` | calendar dates, francs and percentage thresholds (no statute) |
| `SwissLaw.Time` | working days, Easter, holidays, the end and suspension of time limits (Art. 44–46 BGG, paraphrased; Art. 110 Abs. 3 BV) |
| `SwissLaw.Params` | a register of 22 ordinance figures (ERV, BankV, FinfraV, FINIV, KKV, KKV-FINMA, FINMA-GebV, FinfraV-FINMA, GwV-FINMA, FIDLEV), each with act, site and quoted source, proved tied to the module that applies it: the constant equals it or the function changes its answer exactly at it |
| `SwissLaw.DelegationBounds` | ordinance figures against the act that delegates them: the BankV sandbox within the BankG fintech cap, the KKV fund-unit limit within KAG Art. 59, the FINIV security equal to the FINIG minimum capital; and FINIV Art. 31 Abs. 2, which lets insurance replace half of the own funds FINIG Art. 23 Abs. 2 requires |
| `SwissLaw.Bank` | one bank record holding every figure once; the records of BankG.Category, ERV.Concentration, ERV.Leverage, ERV.MarketRiskSimple and LiqV are projections of it, the category is always the one Art. 2 BankV gives, and `assess` runs capital, LCR, NSFR, the small-bank regime and the simplified market-risk approach on one bank |
| `SwissLaw.Units` | francs, basis points and counts as distinct types at the boundary: only meaningful operations, a rate plus an amount does not elaborate (`#check_failure`), each typed operation proved equal to the `Nat` one of `Money`, and typed input to the shared bank record |
| `SwissLaw.PfG.Pfandbrief` | PfG Art. 2, 4, 10, 25, 26, 34 and PfV Art. 14b, 15, 18: authorisation of a central and the membership right (more than 60 % domestic mortgage claims), the fifty-fold leverage limit with the ordinance's equity, the lending ceilings of Art. 34 with the 15 % deductions of PfV Art. 15, member cover (110 %, 115 %, 108 %) and non-member cover (105 %) |
| `SwissLaw.BEG.Custody` | BEG Art. 9, 11, 11a, 14, 15, 17, 19, 22: securities available per class with delivery claims counted at most eight days, segregation at home and abroad, foreign sub-custody consent, the right of use, and in liquidation the shortfall filled from the custodian's own holdings and then borne pro rata with replacement claims |
| `SwissLaw.Penal.MoneyLaundering` | StGB Art. 10, 102, 103, 305bis, 305ter: the predicate offence (felony or qualified tax offence above 300 000 francs per tax period, double criminality abroad), the five predicate offences among the 52 sanction clauses of the financial market acts, laundering of laundering only in a serious case, corporate liability independent of a natural person |
| `SwissLaw.VAT.Basics` | MWSTG Art. 10–12, 25, 34–37, 42, 45, 45a; BV Art. 130, 196 Ziff. 14: liability and its turnover thresholds (excluded turnover not counted), the tax on services from abroad for an exempt undertaking above 10 000 francs, the three rates against the constitutional ceiling (8,1 % only with the increase that ends on 31 December 2030), the end of the accommodation rate on 31 December 2027, the flat-rate and yearly-reporting limits (5 024 000 and 5 005 000 francs), the limitation of the right to assess (five years, two after an interruption, ten at most) |
| `SwissLaw.VAT.FinancialServices` | MWSTG Art. 21 Abs. 2 Ziff. 19 and 21 Bst. e, 22, 30, 45a; MWSTV Art. 65, 66: the financial services excluded from the tax and the taxable exceptions (collection, collectors' pieces, custody, fiduciary investments, portfolio management, safe deposit boxes), no option, the tax on services from abroad only on taxable ones, the input-tax correction for mixed use with the year-end correction and the ESTV's flat rates for banks |
| `SwissLaw.VAT.FlatRates` | SaldoV-ESTV (SR 641.202.62; Fedlex gives no abbreviation, the project uses this one) Art. 1 and Anhang, MWSTG Art. 37, MWSTV Art. 86, 88: the 440 activities of the annex at ten rates (0,1 to 6,8 %, all below the normal rate), the 108 000 francs of tax binding before the turnover limit from 3,0 % up (at 6,2 % for financial services the method ends at 1 741 935 francs), the approval of rates with more than 10 % of turnover (same rates added), and the next higher approved rate for an activity without one (the next lower only if none is higher) |
| `SwissLaw.BV.*` | Art. 1, 4, 7–34, 36, 54–135, 136–145, 148–159, 165, 175–176, 192–197: cantons, the federal competences by kind (with the deciding words), the fundamental rights as a catalogue (bearer, legal persons) and the conditions of Art. 36 for restricting them, the debt brake, the composition of the Federal Council and the rotation of its presidency, the dated transitional provisions as deadlines, the referendum classification in closed form, political rights, majorities, the Federal Assembly, referendums, revision and its routes, logic findings |
| `SwissLaw.BankG.Licence` | BankG Art. 1–2, BankV Art. 3–6: licence classification, the 20 depositors and the fintech limit of CHF 100 million |
| `SwissLaw.BankG.LicenceConditions` | BankG Art. 3, BankV Art. 10–17: the licence conditions as a checklist naming each failed condition, the minimum capital (also on conversion), the notification thresholds of 10, 20, 33 and 50 % |
| `SwissLaw.BankG.Resolution` | BankG Art. 25–33: the triggers and the measures the FINMA may order, the approval, rejection and effect of a restructuring plan, the bail-in order of Art. 30b with its preconditions and the 5 % rule for group parents |
| `SwissLaw.BankG.Category` | BankV Art. 2 Abs. 2–3, Anhang 3: the supervisory category from total assets, assets under management, privileged deposits and minimum capital, as the `ERV.Category` other modules take; proved monotone |
| `SwissLaw.BankG.DepositProtection` | BankG Art. 37a–37j: the CHF 100 000 privilege, payouts, the system commitment; BankV Art. 42b from 2027 |
| `SwissLaw.BankG.Insolvency` | InsV-FINMA (successor of BIV-FINMA): scope and the institutions without restructuring, the ten-day rejection period, ex-officio claims, the order of the estate's obligations before creditors (Art. 39), claims not paid out, the ten-year periods, avoidance look-back lengthened by restructuring, and the contracts needing a stay clause (Art. 47) |
| `SwissLaw.BankG.Secrecy` | BankG Art. 47 |
| `SwissLaw.BankG.Systemic` | BankG Art. 7–10a |
| `SwissLaw.ERV.Capital`, `.Leverage` | ERV Art. 41–47e, Anhang 8: minimum capital, buffers, the simplified regime |
| `SwissLaw.ERV.Concentration` | ERV Art. 95–113, 136: large exposures; from 2027, the reporting of large positions towards banks (Art. 100 Abs. 5bis) |
| `SwissLaw.ERV.LargeExposurePositions` | from 2027: RVV-FINMA Art. 1–2, 4–6, 8, 11–13, 15, 17, 19–21, 23, 25, 27–30, 32: connected counterparties, the intragroup limit towards foreign group companies, netting by rank in the trading book, central counterparties, covered bonds, look-through into funds and tranches, collateral exemptions, the reliefs for categories 4 and 5; the total position feeds `ERV.Concentration` |
| `SwissLaw.ERV.Software` | from 2029: ERV Art. 32 Abs. 1 Bst. c, 2bis, Art. 66 Abs. 6: capitalised software of systemically important banks, deducted by a prudential amortisation over at most three years, the rest weighted at 100 % |
| `SwissLaw.ERV.RiskWeights` | ERV Anhang 2, Art. 64–70: the risk weights of the SA-BIZ by position class and rating class, cell by cell; several ratings (Art. 64 Abs. 6), short-term ratings, unrated banks by sub-class, SMEs by turnover or staff |
| `SwissLaw.ERV.Mortgages` | from 2027: ERV Art. 72a–72e, Anhang 3 Ziff. 3: the loan-to-value ratio, the risk weight by band and use, the fallback weights, subordinated claims, construction loans; proved: no table falls as the ratio rises |
| `SwissLaw.ERV.BookBoundary` | ERV Art. 4b–5a with HBEV-FINMA Art. 3–6: trading book or banking book as a classifier (the banking-book list, the legal barrier, trading purposes, the positions that must be traded and the deviations allowed), and reclassification with its surcharge; proved that nothing on the banking-book list reaches the trading book and that a reclassification never lowers the requirement |
| `SwissLaw.ERV.MarketRiskSimple` | ERV Art. 83–86a with MarV-FINMA: the simplified standard approach for market risk: eligibility, scaling (1.3, 3.5, 1.2, 1.9), specific interest-rate risk with the rates of Anhang 5, equity, currencies and gold, commodities under the simplified procedure; proved a gap in Anhang 5 at exactly 6 and 24 months |
| `SwissLaw.ERV.Collateral` | KreV-FINMA Art. 85–101 and Anhang 3: financial collateral under the simple approach (20 % floor, the 0 % and 10 % cases, core market participants, qualified repos) and the comprehensive approach (the standard haircut table, the 8 % currency haircut, holding periods, the adjusted exposure); proved that haircuts never fall with longer maturity or lower quality |
| `SwissLaw.ERV.SaCcr` | ERV Art. 57 Abs. 1, KreV-FINMA Art. 3–27 and Anhang 1 Ziff. 15: SA-CCR as far as the text states it: netting conditions, the 1.4 × (RC + PFE) credit equivalent and its zero and capped cases, the supervisory factors, correlations and volatilities, adjusted notionals, MPOR floors, the scaled effective notional, maturity bands and full netting by hedging set (currencies; interest with the stated alternative to partial netting); the image formulas of Anhang 1 are inputs |
| `SwissLaw.ERV.ConnectedGroups` | ERV Art. 96 Abs. 5, 109 with RVV-FINMA Art. 1–2 (from 2027): groups of connected counterparties computed from links of control and dependence (a union-find as relabelling); proved that two counterparties share a group exactly when a chain of links joins them, so the groups partition the counterparties |
| `SwissLaw.ERV.NthToDefault` | from 2027: RVV-FINMA Art. 14: nth-to-default swaps: protection bought does not reduce the position and adds at most the outstanding premiums; protection sold leaves out the N−1 smallest names by risk-weighted amount, with N falling by one per default; proved how many names are left out |
| `SwissLaw.ERV.TradingBookPositions` | from 2027: RVV-FINMA Art. 7–10: trading-book holdings turned into positions towards counterparties under the simplified, standard and model approaches (book or LEX value, mapped derivatives without generated government bonds, sold protection, credit-linked notes twice, jump-to-zero, credit equivalents); proved that the approach matters only for securities |
| `SwissLaw.ERV.LargeExposureCheck` | ERV Art. 95–101 with RVV-FINMA: one function from a book of counterparties and the parts of their positions to the check of each (total, large exposure, limit outcome); proved that every violation is among the large exposures |
| `SwissLaw.ERV.SoftwareCapital` | ERV Art. 32 Abs. 2bis with Art. 42: the software rule of 2029 carried into the capital ratios (CET1 after the deduction, the risk-weighted software at 100 %); proved that the rule never makes a bank fail a minimum it met under the full deduction |
| `SwissLaw.ERV.Transitional` | ERV Art. 148e–148i: the transitional provisions as dated parameters: the equity-weight phase-in (220/280/340 % and 160/190/220 %, not for the IRB), ratings based on a state guarantee until 2027, the recipient of large-exposure reports until 2025, and the original loan-to-value value for existing positions; proved that the weights rise over time and that every phase-in has ended by 1 January 2028 |
| `SwissLaw.ERV.SystemicTable` | ERV Anhang 9 (Art. 129): the published surcharge tables of systemically important banks, in force and from 2027; proved that the 2027 size surcharge is never higher, and that the table in force has a gap at exactly 1341 billion that the 2027 version closes |
| `SwissLaw.ERV.Countercyclical` | ERV Art. 44, 44a, Anhang 7: the Swiss buffer on residential mortgages (2.5 %, with the IRB floor phased in), when the extended buffer applies, and its rate weighted by jurisdiction; proved that the weighted rate never exceeds 2.5 % or the highest rate of any state |
| `SwissLaw.ERV.LeverageExposure` | ERV Art. 42a and LROV-FINMA Art. 3–22: the leverage exposure measure from its four components (balance sheet, derivatives at 1.4 × (RC + add-on), SFTs with or without netting, off-balance-sheet credit equivalents); proved that netting never raises the SFT counterparty exposure |
| `SwissLaw.ERV.OperationalRisk` | ERV Art. 90–94: operational risk under the standardised approach: the business indicator component in three brackets (12 %, 15 %, 18 %), when the internal loss multiplier is one, the loss component (15 × the ten-year average of losses over 25 000 francs) and the minimum capital; the business indicator and a loss-based multiplier are inputs (the formulas of Anhang 5a are images in the source) |
| `SwissLaw.ERV.OutputFloor` | ERV Art. 45a Abs. 3, Art. 77 Abs. 2, Art. 148e: the output floor and its phase-in (60 % in 2025, 65 %, 70 %, 72.5 % from 2028); proved that the floor never falls over time and that from 2028 the result is at least 72.5 % of the standardised amount |
| `SwissLaw.ERV.ThresholdDeductions` | ERV Art. 35–40: the threshold deductions from CET1 at 10 % (thresholds 1 and 2) and 15 % (threshold 3) as a calculator; proved that the threshold-3 deduction is the smallest that meets Art. 35 Abs. 4 |
| `SwissLaw.ERV.Systemic` | ERV Art. 124–133, 148d: going and gone concern |
| `SwissLaw.LiqV.Ratios` | LiqV Art. 12–17h: LCR, HQLA caps, NSFR |
| `SwissLaw.LiqV.StableDeposits` | from 2027: LiqV Art. 16 Abs. 3bis–3ter, LiqV-FINMA Art. 46, 47, 50: stable deposits, the order in which the deposit insurance counts, deposits above CHF 1,5 million |
| `SwissLaw.LiqV.Outflows` | from 2027: LiqV Art. 16, Anhänge 2 and 3, LiqV-FINMA Art. 54, 56 Abs. 6, 60, 68, 69, 71, 73, 74, 76, 80: the LCR as a calculator, every outflow and inflow class with its rate, the class of a position in several, small businesses, operative deposits of categories 4 and 5, the look-through of Art. 60, facilities, the rollover rule of Ziff. 14.1 |
| `SwissLaw.LiqV.RatingTriggers` | LiqV-FINMA Art. 65 (from 2027): collateral, early repayment and contingent liabilities triggered by a downgrade of up to three notches, counted in full under Anhang 2 Ziff. 5.2 LiqV |
| `SwissLaw.LiqV.OperativeDerivatives` | LiqV-FINMA Art. 56 Abs. 1–3 and Art. 64 (from 2027): the five conditions for operative deposits, deposits of other banks, and the net outflow from derivatives netted per counterparty; proved that netting never raises the outflow and never nets across counterparties, and a conflict between Art. 56 Abs. 2 and Abs. 3 |
| `SwissLaw.LiqV.RetailClassifiers` | LiqV-FINMA Art. 44, 45, 48, 49, 51 (from 2027): deposits under notice, structured products, early withdrawal, precious-metal accounts and medium-term notes as classifiers into the outflow classes of Anhang 2 LiqV; proved that a medium-term note is never a stable deposit |
| `SwissLaw.LiqV.RetailAllocation` | LiqV-FINMA Art. 46 Abs. 3 and 50: the deposit-insurance cap allocated across the retail book (term deposits of more than 30 days first) before the outflow lines are formed; proved that the lines add up to the deposits, that no more is stable than the cap, and that below the cap every stable candidate stays stable |
| `SwissLaw.LiqV.Hqla` | LiqV Art. 15a–15b: HQLA categories 1, 2a and 2b as predicates over a description of the asset (obligor, guarantee, risk weight, currency, issuer, rating), with the 2027 additions (cantonal bonds in francs, Abs. 2bis) behind a switch, and the valuation haircuts; proved that 2027 only widens category 1 and that a bank's own debt is not HQLA |
| `SwissLaw.LiqV.ForeignCurrency` | LiqV Art. 17, 17a with LiqV-FINMA Art. 32 and 34 (from 2027): significant foreign currencies (over 5 % of liabilities), the LCR per currency without the inflow cap, no double counting, foreign-currency HQLA for the LCR in francs (25 % threshold, 8 % and 10 % currency haircuts, 40 % cap); proved the stated total haircuts of 21.8 % and 23.5 %, and that a «negative» currency LCR means net inflows |
| `SwissLaw.LiqV.Horizon90` | LiqV Art. 23–24, Anhänge 6–8: the 31–90 day horizon of systemically important banks: the additional 5 % and 17 % on short deposits (tied to the LCR outflow classes), the weighted positions of 31 to 90 days, the eligible securities of Anhang 8 with their haircuts and the 30 % cap; proved that securities alone never meet a positive requirement |
| `SwissLaw.LiqV.Nsfr` | LiqV Art. 17g–17p, Anhänge 4 and 5: the NSFR as a calculator: the ASF and RSF factor tables (generated from the source), residual maturity under the options rules, lowest ASF / highest RSF factor where several apply, liabilities by kind and maturity, the mortgage split over 60 % LTV, derivatives, off-balance-sheet lines, interdependent positions; proved the factor tables ordered by group and a gap for equity instruments with six to twelve months left |
| `SwissLaw.OffV.Disclosure` | OffV-FINMA: full or partial disclosure, the special cases of Art. 7, the mandatory tables of Art. 4 Abs. 4, the 77 rows of Anhang 1 with their frequency per column (generated from the source), the deadlines of Art. 14; proved that the annex agrees with Art. 4 Abs. 4 and Art. 5, and a conflict over table CCA |
| `SwissLaw.FIDLEG.Clients`, `.Conduct` | FIDLEG Art. 3–20: client segments, opting, tests, information duties |
| `SwissLaw.FIDLEG.Prospectus`, `.Payments` | FIDLEG Art. 25–26, 35–59: conflicts and third-party payments, prospectus and key information document |
| `SwissLaw.FIDLEG.ReviewPeriods` | FIDLEG Art. 53 with FIDLEV Art. 68–69: the review body's periods (10 calendar days, 20 for new issuers, restarting with each amendment), who is a new issuer, silence never approves; the periods computed with `Time.lean` both as calendar days and under the VwVG rules |
| `SwissLaw.FIDLEG.Ombuds` | FIDLEG Art. 74–79: the duty to join an ombuds office by the clients' statutory class, admissibility of a mediation request, the end of mediation once another forum is seised, when to inform clients |
| `SwissLaw.FIDLEG.Suitability` | FIDLEG Art. 10–14 with FIDLEV Art. 16–17: the appropriateness and suitability tests carried out: knowledge of client or representative, suitability at portfolio level against an agreed strategy, and the outcomes (notice for execution only, warning, advice against, knowledge made up by explanation, the presumption for professional clients) |
| `SwissLaw.FIDLEG.Fidlev` | FIDLEV Art. 4–18 and 80–91: joint clients (the most protective segment), the assets that count for an opting-out and joint declarations, what providers state about themselves, own instruments, execution only and when the key information document may follow the trade, accounts within ten working days, the mandate that removes the KID duty, instruments treated as shares, the number of KIDs, languages, yearly review |
| `SwissLaw.KAG.QualifiedInvestors` | KAG Art. 10 |
| `SwissLaw.KAG.FundTypes` | KAG Art. 7, 10, 40, 98, 110, 118a, 120–123 with KKV Art. 5 and 129a: which investors each legal form may take (contractual fund, SICAV, SICAF, KmGK, single-investor fund, L-QIF with and without direct real estate), and when a foreign fund needs approval or a representative |
| `SwissLaw.KAG.Diversification` | KKV Art. 78, 82, 83: risk spreading of securities funds; at least 16 issuers, 5 for an index fund |
| `SwissLaw.KAG.RealEstateFunds` | KKV Art. 86–89, 96, 100: residential, mixed and commercial buildings by commercial income, at least ten properties none above 25 %, the caps by asset class and the joint 40 % cap, encumbrance of a third (half for a time) with credit lines counted, and the borrowing, pledging and exposure limits of other funds |
| `SwissLaw.KAG.FundRisk` | KKV-FINMA (with KKV Art. 72 Abs. 3): securities lending and repo limits, 100 % collateral, total exposure under the commitment approach (100 %, 200 %, 210 %), VaR parameters and the twice-the-reference limit, backtesting outliers, cover with a 15 % haircut on shares, collateral diversification, how often prices are published |
| `SwissLaw.KAG.LQIF` | KAG Art. 118a–118p with KKV Art. 126c–126q: the Limited Qualified Investor Fund: legal forms, who runs it, the change of status from a supervised fund (two thirds of entrepreneur shares for a SICAV), the reporting and start-up deadlines, redemption at least every five years, and its limits, proved equal to those of alternative funds |
| `SwissLaw.FINMAG.Levy` | FINMA-GebV Art. 8, 9, 13, 16: hourly rate, surcharge, refund threshold, base levy |
| `SwissLaw.FINMAG.FeeSchedule` | FINMA-GebV: the 45 fee ranges of the Anhang generated from the source, when a fee is lawful (in range or by time, with the surcharge), and the base levies of every supervisory area |
| `SwissLaw.FINMAG.Supervision` | FINMAG Art. 3, 29–37: supervised persons, measures |
| `SwissLaw.FINIG.Cascade`, `.Capital` | FINIG Art. 6, 11, 22–24: licence cascade, de minimis, capital |
| `SwissLaw.FINIG.PortfolioManagers` | FINIG Art. 20–23 with FINIV Art. 19–31 and FINIV-FINMA Art. 1–3: when the activity is commercial, qualified managers (five years, 40 hours), the size bands for a supervisory body and for relief from independent risk control, subordinated loans amortised over five years, professional liability insurance for up to half the own funds net of the deductible |
| `SwissLaw.FINIG.SecuritiesFirms` | FINIG Art. 41–46 with FINIV Art. 65–70a: the three kinds of securities firm and when each is commercial, the organisation required of client dealers and market makers, 1.5 million of capital, own funds of a quarter of fixed costs up to 20 million, and eligible own funds with the 40 % rule for subordinated bonds read two ways |
| `SwissLaw.FinfraG.Holdings` | FinfraG Art. 120, 125, 135, 136, 163: disclosure, mandatory offer, opting up and out |
| `SwissLaw.FinfraG.MinimumPrice` | FinfraG Art. 135 Abs. 2 with FinfraV-FINMA Art. 42–43: the minimum price of a mandatory offer as the higher of the 60-day volume-weighted average (or a valuation if illiquid) and the highest price paid in the twelve months before publication, adjusted for other consideration |
| `SwissLaw.FinfraG.Derivatives` | FinfraG Art. 97–110, FinfraV Art. 88: counterparties, clearing, reporting, risk mitigation |
| `SwissLaw.FinfraG.RollingThreshold` | FinfraG Art. 99 with FinfraV Art. 88–89: the 30-working-day rolling average of gross OTC derivative positions and the small-counterparty status day by day, with the four months of grace after an excess |
| `SwissLaw.FinfraG.MarketAbuse` | FinfraG Art. 142–143, 154–155 |
| `SwissLaw.FinfraG.Venues` | FinfraG Art. 26–46: exchanges, multilateral trading facilities and organised trading facilities told apart by their features, the licence an OTF needs, and the duties of each kind |
| `SwissLaw.FinfraG.FinmaNumbers` | FinfraV-FINMA: periods in trading days, weeks and months, the disclosure deadlines (4 trading days, 20 after inheritance, 2 to publish), the positions banks may leave out of a disclosure (5 %, 5 %, two days, 10 % overall), the mandatory offer within two months |
| `SwissLaw.FinfraG.ForeignVenues` | FinfraG Art. 41–41c: recognition of foreign venues for direct access by Swiss participants and, until the end of 2028, for trading Swiss shares, with the 2018 grandfathering; proved against the generated structure of the 2029 text that only Art. 41 remains |
| `SwissLaw.GwG.DueDiligence`, `.Reporting` | GwG Art. 3–10a, GwV Art. 12a–12b, GwV-FINMA thresholds: identification, beneficial owners, reporting, freezing; GwV-FINMA Art. 56 Abs. 2 from 2027 |
| `SwissLaw.GwG.Thresholds` | GwV-FINMA: all 29 franc thresholds in one table, each with its article, its comparison word («nicht mehr als», «übersteigen», «erreichen oder übersteigen») and its period; proved the constants used elsewhere equal to the table, every waiver an upper limit and every duty a lower one, and the mixed boundaries of the linked-transaction thresholds |
| `SwissLaw.GwG.RiskCriteria` | GwG Art. 2a with GwV-FINMA Art. 13–14: who is a politically exposed person on a given day (domestic PEPs cease 18 months after leaving office, foreign and international ones never), the higher-risk relationships «in jedem Fall» and with further criteria, the roles of Art. 13 Abs. 5, the intermediary's relevant criteria, and higher-risk transactions; proved agreement with `GwG.Profile.higherRisk` |
| `SwissLaw.Penal.Table` | 52 sanction clauses across eight acts |

The theorems and definitions can be searched in [docs/api.html](docs/api.html)
(`lake exe api`). `lake exe swisslaw` answers JSON requests on the command line
(capital, liquidity, double majority, time limits).

Not yet covered in meaning:

- in the Constitution: fundamental rights (Art. 7–36), the division of powers
  (Art. 42–135), the Federal Council and the courts (Art. 174–191c);
- the FIDLEV;
- most of the KAG and the FinfraV;
- the FINMA ordinances other than the GwV-FINMA thresholds, and the RVV-FINMA
  and LiqV-FINMA of 2027 (formalized in their computable parts; not their
  internal models, the 31–90 day horizon of systemically important banks or
  the LCR per currency).

### FINMA's tasks and circulars

`tools/finma_tasks.py` lists every paragraph of the acts and Federal Council
ordinances that gives FINMA rules to make («Die FINMA regelt …», «erlässt
…», «legt … fest», «kann … vorsehen») or by which the Federal Council «kann
die FINMA ermächtigen». Case-by-case powers are left out. For each, it notes
whether a FINMA ordinance or a FINMA circular names that article as its legal
basis (`SwissLaw/Gen/FinmaTasks.lean`, [views](docs/views.html#finma)).
141 paragraphs give FINMA such a task: FINMA ordinances name
84, circulars alone 25 (19 of them
in the LiqV, by the liquidity circular), and 32 are named by
neither. A paragraph neither names is no error: a text may rest on it without
naming it, or FINMA may not use a power at all. The staff ordinance is left
out of this map: what it asks FINMA to make are internal staff regulations.

The converse question asks whether every FINMA ordinance rests on a delegation.
[results/finma-bases.csv](results/finma-bases.csv) classifies each of the 101
provisions the ingresses of FINMA ordinances name. 87 hold a delegation to
FINMA, three sit in an article that holds one, four apply another act
«sinngemäss», and four are in acts outside the project. Every basis line of an
article names an act its ordinance's ingress names too. Three bases give FINMA
no power to make rules: KAG Art. 128 Abs. 2 (KKV-FINMA) is repealed; KAG
Art. 138 Abs. 3 (InsV-FINMA) is the usual power for orders in bankruptcy; and
BankV Art. 35 Abs. 4 (RelV-FINMA) is a power to demand sub-group accounts in
the single case, which no provision of the ordinance uses (finding
RelV-FINMA-Ingress-BankV-35-4). The kernel checks the list
(`SwissLaw.Gen.FinmaTasks.ingress_without_delegation`).

The 32 circulars in force are read from FINMA's PDFs
(`tools/fetch_finma.py`, `tools/circulars.py`). Only their numbers, titles,
dates, stated legal bases and citations are kept, in
[data/circulars.json](data/circulars.json); no text. Every citation of the
acts here is checked against the current version (`SwissLaw/Gen/Circulars.lean`).
16 do not resolve. Among them:

- FINMA-RS 2025/4, in force since 1 July 2025, names ERV Art. 91 Abs. 3 as a
  legal basis. Since 1 January 2025 Art. 91 has had no paragraphs.
- FINMA-RS 2011/2 cites ERV Art. 42 Abs. 2 Bst. a–f, and FINMA-RS 2019/1
  ERV Art. 76; both changed with the ERV of 1 January 2025.
- FINMA-RS 2017/5, last amended on 26 June 2024, cites Art. 5a and 5b of the
  AVO-FINMA. The new AVO-FINMA, adopted the same day, has neither.
- FINMA-RS 2011/1 cites GwV Art. 2 Abs. 1 Bst. a, which the GwV of
  1 October 2026 no longer has.

Second readings of the cases the parser cannot settle are in
[data/circulars-notes.json](data/circulars-notes.json).

### The law on 1 January 2027

Fedlex already lists the versions of seven of the acts that enter into force on
1 January 2027 (FINMAG, BankV, ERV, LiqV, GwV-FINMA, FinfraV, FINMA-GebV), and
two FINMA ordinances adopted in 2026: the RVV-FINMA on risk diversification and
the LiqV-FINMA on liquidity. They replace FINMA circulars 2013/7, 2019/1 and
2015/2, repealed the same day ([tools/upcoming.json](tools/upcoming.json) names
FINMA's announcements). `tools/upcoming.py` runs the project's checks on the law
as it will stand and compares the results with the law in force
([views](docs/views.html#upcoming), [data](docs/data/upcoming-2027.json)). The
structure of the nine acts is generated in `SwissLaw/Gen/Upcoming2027/`, their
text is in `sources/upcoming/`, and the kernel checks the citations into them
in `SwissLaw/Gen/Upcoming2027.lean`. The view shows every changed article of an act
in force side by side, before and after, with the changed words marked (35 in
2027, 7 in 2029); the articles the Lean modules formalize are flagged.

Each margin number of the three circulars is mapped to the provision that
replaces it (`tools/concordance.py`, [results/concordance.csv](results/concordance.csv)),
from FINMA's own concordance tables in the explanatory reports to the two
ordinances, transcribed in [data/concordance.json](data/concordance.json). The
tool expands their ranges over the margin numbers of each circular, and the
kernel checks that every article they name is in the ordinance of 2027
(`SwissLaw.Gen.Concordance`). Of 2013/7's 17 margin numbers 8 are taken over, of
2019/1's 105 97, of 2015/2's 486 392 (8 were already repealed); the rest are in
no row of the tables, among them the circulars' opening margin numbers on purpose
and definitions. Two margin numbers the LiqV-FINMA report assigns do not exist
in circular 2015/2: Rz 294.5 (to Art. 82) and Rz 391.1 (to Art. 94); the
circular's blocks end at Rz 294.4 and 391.

The margin numbers the tables leave out were each compared with every provision
of 2027 that could take them over (the new ordinance, the Federal Council's
ordinance it implements, the annexes in windows of 80 words). The comparison asks
what share of the margin number's content words one provision contains. Of
2015/2's 86, nine are carried all the same, though the table omits them. For
example, Rz 396 is LiqV-FINMA Art. 96 Bst. c almost word for word, Rz 171 is
Art. 30 Abs. 2, and Rz 199.4 is Art. 47 Abs. 4 Bst. b. Sixteen are partly
carried, 41 have no counterpart, and 20 are too short to compare (list
introductions). Of 2013/7's nine, none is carried. Circular 2019/1 has no text
for its eight. Only numbers, provisions and shares are recorded, never the
circulars' text.

- No amendment of 2027 writes a deadline that has already passed when it enters
  into force. The changed acts keep nine transitional deadlines that passed
  before 2027 (BankV Art. 69 Abs. 2 and 3, ERV Art. 148b, FinfraV Art. 129 and
  133, the last extended three times to 30 September 2023), unchanged from
  today's text (`deadlinesPassed` in `docs/data/upcoming-2027.json`).
- No citation between the acts that resolves today fails in 2027, and none in
  the circulars that stay in force. The two failing citations in the FINMAG of
  2027 fail today too.
- One formalized provision is repealed, GwV-FINMA Art. 10 Abs. 3, and 17 are
  reworded. All are formalized in both versions, the new one checked against
  the text of 2027: BankV Art. 42b Abs. 1 and 2 (the 2027 privileged
  amount is proved never to exceed today's), GwV-FINMA Art. 56 Abs. 2 and the
  other GwV-FINMA changes (`GwG.FinmaChanges2027`), LiqV Art. 15a Abs. 1, the
  ERV changes (`ERV.Changes2027`), FinfraV Art. 62 Abs. 1 Bst. f
  (`FinfraG.RepositoryAccess`) and FINMA-GebV Art. 3 Abs. 1 Bst. a and abis
  (`FINMAG.Levy`), and LiqV Art. 17l Abs. 1 and 17p (`LiqV.Nsfr`).
- Two citations that fail today go in 2027 because the amendment rewrites them:
  FINMA-GebV Art. 3 Abs. 1 Bst. a and abis cite the repealed FINMAG Art. 15
  Abs. 2 Bst. a, and from 2027 cite Bst. abis.
- The LiqV of 2027 says which retail deposits are stable, and the LiqV-FINMA
  gives the conditions: `SwissLaw.LiqV.StableDeposits` formalizes them, with
  the order in which the deposit insurance is counted.
- The LCR becomes a calculator (`SwissLaw.LiqV.Outflows`): each line of the
  report gets its class of Anhang 2 or 3 LiqV, by the rules of the LiqV-FINMA
  where they decide it. The weighted lines give the net outflow of Art. 16,
  and the ratio follows. Proved: a position in several classes takes the
  highest outflow rate and the lowest inflow rate, no weighted line exceeds its
  amount, the retail and operative splits keep the whole deposit, and the
  reading adopted for the rollover rule of Ziff. 14.1 is never below the Basel
  one.
- The RVV-FINMA says how the position towards a counterparty is computed
  (`SwissLaw.ERV.LargeExposurePositions`). Netting in the trading book lets a
  short offset only a long of equal or higher rank; the greedy offset is proved
  never to exceed the longs. The look-through decides where each fund asset
  goes. The reliefs for categories 4 and 5 are proved to relieve only: hidden
  reserves never make a position a large exposure, and the 50 % for short-term
  interbank positions (with the transition of Art. 32 to the end of 2027) and
  the 0 % below a loan-to-value of 50 % never weight above the position.
- ERV Art. 100 Abs. 5bis adds a report of large positions towards banks
  (`SwissLaw.ERV.Concentration`).
- FINMA's tasks: of 144 paragraphs, FINMA ordinances name 90 (84 today) and
  circulars alone 8 (25). The LiqV-FINMA rests on the LiqV as a whole
  and names none of its articles, so 22 liquidity tasks that the circular
  named are named only that way.
- The French and Italian texts of 2027 have the structure of the German ones,
  except for the three Italian differences the LiqV has today; the 73 in the
  Italian FinfraV and the one in the Italian GwV-FINMA are gone.

### The law on 1 January 2029

`tools/upcoming.json` lists the dates as cumulative steps: the law of 2029 is
the law of 2027 with the changes of 2029, and it is compared with the law of
2027 ([data](docs/data/upcoming-2029.json), structure in
`SwissLaw/Gen/Upcoming2029/`, checks in `SwissLaw/Gen/Upcoming2029.lean`).
Fedlex lists versions of three acts for that date:

- **ERV.** The amendment of 22 April 2026 (AS 2026 207) puts Art. 32 Abs. 1
  Bst. c, Abs. 2bis and Art. 66 Abs. 6 into force two years after the rest
  (Ziff. IV Abs. 2): a systemically important bank no longer deducts software
  it capitalises from CET1 in full. It deducts only what a prudential
  amortisation over at most three years runs ahead of the accounting one, and
  risk-weights the rest at 100 %. `SwissLaw.ERV.Software` formalizes it: the
  deduction and the amount weighted add up to the book value, the CET1 kept is
  exactly the amount weighted, and after the prudential period the software is
  deducted in full, as before.
- **FinfraG.** The amendment of 17 March 2023 on the recognition of foreign
  trading venues for Swiss shares (AS 2023 731) is in force «vom 1. Jan. 2024
  bis zum 31. Dez. 2028». Unless the Federal Council extends it, Art. 41a–41c
  and 163a lapse and Art. 41 gets its earlier heading back. No act of the
  project and no circular cites them; a document that does is flagged.
- **BV.** Art. 127, on the taxation of second homes (AS 2026 212): a new Abs.
  2bis lets the cantons depart from the principles of Abs. 2 for property taxes
  on second homes mainly used by their owners, provided neither the
  Confederation nor the cantons tax their rental value. Its effect on the
  formalized provisions, recorded in `BV.Competences`: none. That table cites
  Art. 127 at Abs. 3, unchanged, and its kind stays the same; Abs. 2bis is
  formalized there (`mayDeviate`, false while either taxes the rental value).
  No other module cites Art. 127.

Fedlex has not published the text of the ERV and FinfraG of 2029 yet. They are
built (`tools/consolidate.py`): the ERV from the ERV of 2027 and the paragraphs
the amendment quotes, the FinfraG from today's FinfraG without the lapsing
provisions and with Art. 41 from the version before 2024. The data and the
generated modules say so, and the view ([views](docs/views.html#upcoming/2029-01-01))
explains each built version: from which version, by which act (linked to
Fedlex), the articles it changes, and how the builder fares on the amendments
whose result Fedlex has published. `tools/fetch.py --upcoming` asks Fedlex each time and
reports when the published version can replace the built one.

The builder is tested against amendments whose result Fedlex has published
(`tools/builder_test.py`, `data/builder-tests.json`): the ERV, LiqV and BankV of
2027, rebuilt from the versions before and AS 2026 207 in three languages, agree
with the published text in 249 of 253 provisions. The four others are one
editorial change the amendment does not quote: when LiqV Art. 15a Abs. 1 Bst.
dbis was inserted, the consolidation dropped «sowie» (Italian «nonché») at the
end of Bst. d. The differences are recorded in `results/builder-tests.json`.

Drafts are a step of their own, kept apart from adopted law
(`tools/proposed.py`, `data/proposed.json`). The consultation opened on 12 August
2026 on the BankG (with eight acts amended in its annex) and the LiqV, closed on
19 November 2026, is read from its official PDFs (text in `sources/proposed/`):
180 changes, of which 77 amend, 64 insert, 7 repeal and 1 renumbers an article,
the others being headings, transitional provisions and annexes. Nothing of it
enters the generated acts or the checks of the law in force and ahead.
`SwissLaw/Gen/Proposed.lean` proves that no step is adopted, that every article
a draft inserts is absent from the act in force and every one it amends or
repeals is present, and lists the 45 formalized provisions it would change
(BankG Art. 3, 9, 10, 25–33, 37a–37i, FINMAG Art. 29–35), each in force now.
The list is in `results/proposed.json`.

FINMA's announced projects are dated steps of their own, plans and not law
(`tools/finma_projects.py`, `data/finma-projects.json`, from FINMA's overview of
1 September 2026): eight projects, seven with a planned entry quarter, from the
revised circular on video and online identification (Q4/26) to the revised
interest-rate circular and HBEV-FINMA (Q1/28). `SwissLaw/Gen/FinmaProjects.lean`
proves that each project's stages come in order, and that the two projects
replacing circulars by ordinances (LiqV-FINMA for RS 2015/2, RVV-FINMA for RS
2019/1 and 2013/7) are planned for the day the law ahead repeals those circulars.
One plan comes before its basis: the HBEV-FINMA revision is to carry out ERV Art.
32 Abs. 2bis and is planned for the first quarter of 2028, but that paragraph
enters into force on 1 January 2029.

`Act.allInForce`, by which the hand-written modules show that every provision
they formalize is in the generated structure, is decided in one pass over the
articles when the citations follow the order of the act, as 121 of the 123
lists do. The others fall back to searching for each citation.
`Act.allInForce_sound` proves that both ways mean the same. The hundred
citations of `BV.Competences` are checked in 2.6 s instead of 8.3 s.

Paths are strings in the structure (`"1/d/2"`), and `SwissLaw/Kernel/Path.lean`
gives them a type: a list of segments, each a number with an optional Latin
suffix or letter («1bis», «5a»), a letter («abis»), a transitional item («Z14»)
or a decimal outline number («1.1.2»). It has a parser and renderer the kernel
evaluates, the parent and containment relations, and the citation form
(`cite` gives «Abs. 2 Bst. c Ziff. 1»). `SwissLaw/PathCheck.lean` proves that
every subdivision of every version of every act is well formed: its path
parses and renders back, occurs once in its article, and its parent exists.
Exactly two exceptions remain, both in the XML of earlier consolidations that
Fedlex has since corrected. In LiqV Art. 15b (2020–2023), Abs. 2 is tagged
inside Abs. 1. In FINMA-GebV Art. 3 (2020–2024), the letter is printed
«a^ter^ter». The check also found two generator faults, now fixed: an
unnumbered introductory sentence (StGB Art. 323, 324) and the closing sentence
after a list (PfG Art. 46) had been given subdivisions of their own.

Each of the 1326 provisions the Lean modules formalize has a timeline
(`tools/timeline.py`, [view](docs/views.html#timeline)). It shows the
amendments from the footnotes, its wording in every cached version and in the
law ahead, and the drafts that would change it. The footnotes are read per
subdivision (`docs/data/history.json`: «2/c», or empty for the article as a
whole), so a timeline lists only the amendments of the provision, of what
contains it, or of what it contains, not those of a sibling paragraph. The day
its wording in force applies from is exact for 225 provisions: the cached
versions show the change and a single amendment falls in that interval. For
the others it is an upper bound. Where no amendment concerns the provision, its
wording is as old as the article, and the article's earliest amendment bounds
it. This tightens 98 bounds; BV Art. 112 Abs. 1 dates from before the 2008
vote that amended its Abs. 2–4. 23 provisions change in the law ahead and 45
in a consultation draft.
`SwissLaw/Gen/Timeline.lean` proves every timeline in order.

«Valid on» a date: `python3 -I tools/valid_on.py --on 2027-03-01` lists, for every
act, the version Fedlex applies that day and the one the project models.
`data/versions.json` records the dates of the 445 consolidated versions of the
43 acts (Fedlex asked on 12 December 2026), and `SwissLaw/Gen/ValidOn.lean`
gives `versionOn` and `modelledOn` and proves that every modelled version is one
Fedlex lists, that no act was modelled with an older version on the day Fedlex
was asked, and that on each step's date the two agree.

The lag between the AS and the consolidated text (`tools/as_lag.py`, from
Fedlex's record of which consolidated version each amendment went into; asked
2026-12-12): of 147 amendments since Fedlex records publication days, the
consolidation followed the AS after 5 days at the median, 101 within a week, at
most 321 days; 19 were consolidated only after they had entered into force. One
is pending: the ERV of 1 January 2029 (AS 2026/207), which the project builds
from the AS itself.

The dates of the amendment footnotes against the AS publications
(`tools/as_dates.py`; Fedlex asked 2026-12-14). Each footnote names the
amending act's adoption and its entry into force, and cites its AS publication.
Fedlex records the same publication with its own adoption day and entry into
force. Of the 2420 footnotes with an AS reference:
- 2149 agree;
- in 270 the footnote's entry into force is later. These are acts that enter into
  force in stages: Fedlex keeps the first date, the footnote the provision's own;
- 1 differs. For the initiative for a 13th AHV pension (AS 2024 197), Fedlex
  dates the federal decree 3 March 2023. The footnote has 17 March 2023, and the
  vote was on 3 March 2024: Fedlex's metadata has the vote's day with the
  decree's year.

For a constitutional amendment the footnote dates the popular vote and names
the decree. The decree is what Fedlex dates, so the check accepts it when it
stands anywhere in the footnote.

The dates ahead as a calendar file, [docs/data/law-ahead.ics](docs/data/law-ahead.ics)
(`tools/calendar_ics.py`): the steps of the law (with the acts they change and the
circulars they repeal), the open consultation, and the stages of FINMA's planned
projects, each over the quarter FINMA gives.

Every act is also one Lean value indexed by date, `SwissLaw.Gen.Dated.<Act>`
(`tools/dated.py`): the 162 versions the project has, each with the day it
applies from, and `on d`, the version that applies on a day. These are 109
earlier versions from the cache, whose structure is generated in
`SwissLaw/Gen/Dated/`, the 41 in force, and those of the law ahead. The earlier
versions are every consolidation since 2020 for which Fedlex publishes XML
(`tools/fetch.py --since 2020-01-01`), starting with the one in force on
1 January 2020. Nothing is generated twice: 32 earlier
versions have the articles and subdivisions of the next version and reuse its
structure (with a proof by `rfl` that they agree), and a step of the law ahead
generates only the acts it changes, taking the others from the step before. With it the kernel checks the eleven
citations in FINMA circulars recorded as resolving until a given version: each
resolves in that version and not in the one in force.

Worked examples run under the law of each step (`SwissLaw.StepExamples`):
fourteen examples of the rules formalized in more than one version, each run on
the law in force, of 2027 and of 2029. The kernel proves every result and which
change: twelve in 2027, the foreign venue's recognition in 2029, and one stays
the same. The 22 figures of the parameter register are in the text of every
step (`tools/step_params.py`).

Once a week a scheduled job (`.github/workflows/fedlex-watch.yml`) runs
`tools/watch_fedlex.py`, which asks Fedlex for the versions of every act and
opens an issue (or updates the open one) when a version in force is newer than
the one used, or a version ahead is not yet a step of `tools/upcoming.json`.

No citation that resolves in 2027 fails in 2029, and no formalized provision
changes. Art. 32 Abs. 2bis gives FINMA a new task, technical rules on software
following Delegated Regulation (EU) 2020/2176. The count puts it among the
tasks named by an ordinance because the HBEV-FINMA names ERV Art. 32, but only
Abs. 1 Bst. d and Abs. 2 (in the basis line of its Art. 45): no FINMA ordinance
names Abs. 2bis yet.

## Project

- [REPRODUCE.md](REPRODUCE.md): how to regenerate everything;
- [VERIFICATION.md](VERIFICATION.md): what is checked and how;
- [CORRECTIONS.md](CORRECTIONS.md): errors and their fixes;
- [CONTRIBUTING.md](CONTRIBUTING.md): the layers and the review bar;
- [CHANGELOG.md](CHANGELOG.md): versions;
- [IMPROVEMENTS.md](IMPROVEMENTS.md): the status of the 100-item plan;
- [ROADMAP.md](ROADMAP.md): the 300-item plan that follows it;
- [DECISIONS.md](DECISIONS.md): proposals of reviews that were declined, and why;
- [HazardAnalysis.md](HazardAnalysis.md): what several efforts on the same law teach each other, and the design changes that followed.
