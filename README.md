<p align="center"><img src="assets/flag-ch.svg" alt="Flag of Switzerland" width="96" height="96"></p>

# SwissLaw — Swiss federal law in Lean 4

> *Unus pro omnibus, omnes pro uno.*

A formalization of Swiss federal law as executable definitions and proved
theorems. It starts with the Federal Constitution (BV, SR 101).

This is an independent project. It is not an official publication of the
Confederation, and the flag above marks only the subject matter. The
authoritative texts are those published on [Fedlex](https://www.fedlex.admin.ch).

## Building

```
lake build
tools/audit.sh
```

Needs only the Lean toolchain named in `lean-toolchain` (installed through
[elan](https://github.com/leanprover/elan)); there are no dependencies, not
even Mathlib. The whole library checks in seconds.

`tools/audit.sh` confirms that there is no `sorry`, `admit` or `native_decide`,
and that every theorem depends only on Lean's standard axioms. It also checks
that `sources/` stays under 10 MB. Continuous integration runs both on every
push. How to regenerate the structural layer from the official sources:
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

- **Explore the acts.** For each of the 15 acts, the page shows its articles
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

## Use alongside internal protocols

Organizations subject to Swiss law translate statutes into their own internal
rules: directives, procedures, checklists, onboarding flows, approval matrices
and control frameworks. Today the link between an internal rule and the
provision it implements is usually a citation in a document. A Lean model of
the law can make that link checkable.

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

## Two layers

1. **Structure** (`SwissLaw/Gen`, generated by `tools/generate.py` from the
   official Akoma Ntoso XML on Fedlex). Each act is a Lean value: every
   article, every paragraph (Absatz), letter (Buchstabe) and number (Ziffer)
   below it, and its status (in force or repealed). Every citation of a
   provision of the same act found in the words («Artikel 126 Absatz 3») is a
   Lean value carrying the position of its target. Per act, the kernel checks
   three theorems by `decide`:
   * `ref_faults`: exactly these citations fail to resolve to a provision in
     force (`Ref.ok_sound` turns a passing check into existence);
   * `ids_nodup`: no article designation is used twice;
   * `subs_distinct`: no subdivision designation is used twice within an
     article.
2. **Meaning** (`SwissLaw/BV`, written by hand). Provisions as executable
   definitions with proved consequences: majorities, quorums, time limits,
   classifications.

A structural theorem proves a statement about the text as it was read. It does
not prove that the reading is right: the generator and its citation
recognizer are code, checked by tests rather than proofs. Citations are
recognized by pattern in the German text, and footnotes are excluded.
Citations of other acts («Artikel 3 des Bankengesetzes», «Art. 3 BankG») are
counted, not yet checked.

## Coverage

### Structure

Consolidated versions as listed by Fedlex on 9 December 2026
([results/structure.json](results/structure.json)).

| Act | SR | Version | Articles | Subdivisions | Citations checked | Failing | Citations of other acts |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| BV | 101 | 2024-03-03 | 232 | 832 | 39 | 0 | 5 |
| FINMAG | 956.1 | 2025-04-01 | 82 | 321 | 39 | 2 | 29 |
| BankG | 952.0 | 2026-10-01 | 109 | 432 | 58 | 0 | 66 |
| BankV | 952.02 | 2025-01-01 | 101 | 416 | 43 | 0 | 129 |
| ERV | 952.03 | 2025-01-24 | 212 | 1,078 | 302 | 0 | 61 |
| LiqV | 952.06 | 2025-01-01 | 67 | 294 | 52 | 0 | 17 |
| GwG | 955.0 | 2026-10-01 | 70 | 375 | 103 | 0 | 90 |
| GwV | 955.01 | 2026-10-01 | 39 | 224 | 19 | 0 | 86 |
| GwV-FINMA | 955.033.0 | 2023-01-01 | 84 | 367 | 62 | 0 | 70 |
| FINIG | 954.1 | 2026-10-01 | 78 | 244 | 31 | 0 | 37 |
| FIDLEG | 950.1 | 2026-10-01 | 96 | 415 | 71 | 0 | 29 |
| FIDLEV | 950.11 | 2022-01-01 | 112 | 471 | 13 | 0 | 118 |
| KAG | 951.31 | 2026-10-01 | 166 | 562 | 104 | 0 | 92 |
| FinfraG | 958.1 | 2024-02-01 | 175 | 740 | 121 | 0 | 44 |
| FinfraV | 958.11 | 2025-01-01 | 153 | 781 | 76 | 0 | 139 |
| **All** | | | **1,776** | **7,552** | **1,133** | **2** | **1,012** |

The two failing citations, both in FINMAG ([results/ref-faults.csv](results/ref-faults.csv)):

* Art. 59 Abs. 1 transfers staff «gemäss Artikel 58 Absatz 1». Art. 58 was
  replaced in 2018 by a single-paragraph transitional provision on licence
  applications, so it no longer has an Abs. 1.
* The commencement clause (Art. 61 Abs. 2) lists «58 Absatz 2 zweiter Satz»,
  which also refers to the earlier Art. 58.

One citation names no act although the article cited is not in its own act:
FinfraV Art. 58n cites «Artikel 73a Absatz 1 Buchstabe b oder c». The article's
basis line «(Art. 73f FinfraG)» shows that FinfraG is meant, where Art. 73a
Abs. 1 Bst. b and c exist ([results/implicit-act-refs.csv](results/implicit-act-refs.csv)).

### Meaning

Federal Constitution (version of 3 March 2024), Financial Services Act
(FIDLEG, 1 October 2026), Capital Adequacy Ordinance (ERV, 24 January 2025) and
Liquidity Ordinance (LiqV, 1 January 2025). Each module also proves, against the
generated structure, that every provision it formalizes exists and is in force.

| Module | Provisions |
| --- | --- |
| `SwissLaw.Basic` | calendar dates and time limits (no statute) |
| `SwissLaw.Money` | francs and percentage thresholds (no statute) |
| `SwissLaw.BV.Cantons` | Art. 1, 142 Abs. 4, 150 Abs. 1–2 |
| `SwissLaw.BV.PoliticalRights` | Art. 136, 143, 144 Abs. 1, 145, 175 Abs. 3 |
| `SwissLaw.BV.Majorities` | Art. 142 |
| `SwissLaw.BV.Assembly` | Art. 148 Abs. 2, 149, 150, 151 Abs. 2, 156 Abs. 2, 157, 159 |
| `SwissLaw.BV.Referendum` | Art. 138, 139 Abs. 1–2, 140, 141, 165 |
| `SwissLaw.BV.Revision` | Art. 139 Abs. 3 and 5, 139b, 193, 194, 195 |
| `SwissLaw.BV.Examples` | worked cases (hypothetical figures) |
| `SwissLaw.FIDLEG.Clients` | FIDLEG Art. 4–5: client segments, large companies, opting-out and opting-in |
| `SwissLaw.FIDLEG.Conduct` | FIDLEG Art. 3 Bst. c, 8–16, 19 Abs. 3, 20: tests, inquiry, information and documentation duties |
| `SwissLaw.FIDLEG.Examples` | worked cases (invented parties) |
| `SwissLaw.ERV.Capital` | ERV Art. 41–44a, Anhang 8: minimum capital, capital buffer by category, extended countercyclical buffer |
| `SwissLaw.LiqV.Ratios` | LiqV Art. 12–17h: LCR with the HQLA caps and the inflow cap, NSFR |

Not yet covered in meaning: fundamental rights (Art. 7–36), the division of
powers between Confederation and cantons (Art. 42–135), the Federal Council and
administration (Art. 174–187), the courts (Art. 188–191c), the transitional
provisions (Art. 196–197), and the financial market acts above beyond the
provisions listed.

orities, quorums, time limits,
   classifications.

A structural theorem proves a statement about the text as it was read. It does
not prove that the reading is right: the generator and its citation
recognizer are code, checked by tests rather than proofs. Citations are
recognized by pattern in the German text, and footnotes are excluded.
Citations of other acts («Artikel 3 des Bankengesetzes», «Art. 3 BankG») are
counted, not yet checked.

## Coverage

### Structure

Consolidated versions as listed by Fedlex on 9 December 2026
([results/structure.json](results/structure.json)).

| Act | SR | Version | Articles | Subdivisions | Citations checked | Failing | Citations of other acts |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
