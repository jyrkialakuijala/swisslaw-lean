# The 300-item plan

The [100-item plan](IMPROVEMENTS.md) is complete except for one partial item
(95), which reappears here. This plan lists 300 further improvements (and, in section M, eight more from the hazard analysis),
drawn from the state of the repository at the end of 2026: 37 acts, the law of
2027 and 2029, about 2 200 theorems, the document checker and the views.

Size: **S** a few hours, **M** a day or two, **L** longer. When an item is done,
changed or dropped, it is marked as in the 100-item plan, with the reason.

## A. Meaning: the Constitution and the acts

| # | Item | Size |
|---|---|---|
| 1 | BV Art. 36: the conditions for restricting a fundamental right (legal basis, public interest, proportionality, core content) as a predicate over a described measure — **done** (`BV.FundamentalRights`: `Restriction.defects`) | M |
| 2 | BV Art. 7–35: the fundamental rights as a typed catalogue, with the bearer (natural or legal person) and the article — **done** (`BV.FundamentalRights.catalogue`; legal persons as a reading) | M |
| 3 | BV Art. 42–135: a table of federal competences, each with the article that grants it and its kind (exclusive, concurrent, framework) — **changed**: done for Art. 54–135 (`BV.Competences`, 106 articles, 11 kinds read from the wording); Art. 42–53 allocate nothing by subject | L |
| 4 | BV Art. 126: the debt brake as a computation over a cyclical factor — **done** (`BV.DebtBrake`) | M |
| 5 | BV Art. 175: composition of the Federal Council (seven members, regions and language communities) as constraints — **done** (`BV.FederalCouncil`, with Art. 176; Abs. 4 as a report, not a constraint) | S |
| 6 | BV Art. 196–197: the dated transitional provisions as executable deadlines — **done** (`BV.Transitional`; vote dates are inputs) | M |
| 7 | Referendum classification in closed form (open item 69 of the 100-item plan) — **done** (`referendum_*_iff` in `BV.Referendum`) | M |
| 8 | BankG Art. 3: the licence conditions as a checklist type linked to the BankV — **done** (`BankG.LicenceConditions`) | M |
| 9 | BankG Art. 3 Abs. 5–6: qualified participations, the notification thresholds of 20, 33 and 50 % — **done** (`mustNotify`, with the 10 % threshold of Bst. cbis) | S |
| 10 | BankG Art. 25–37: the protective and restructuring measures as an ordered set of steps with their conditions — **done** (`BankG.Resolution`; Art. 34–37 on the bankruptcy itself are not modelled) | L |
| 11 | BankV Anhang 3: the supervisory category computed from total assets, assets under management, privileged deposits and required capital, so that every module can derive `Category` instead of taking it as input — **done** (`BankG.Category.category`) | M |
| 12 | ERV Anhang 2: risk weights by counterparty class and rating class — **done** (`ERV.RiskWeights`) | L |
| 13 | ERV Anhang 3 Ziff. 3: mortgage risk weights by loan-to-value band, version of 2027 — **done** (`ERV.Mortgages`) | M |
| 14 | ERV Art. 31–40: the threshold deductions (10 % and 15 %) as a calculator — **done** (`ERV.ThresholdDeductions`) | M |
| 15 | ERV: the output floor and its phase-in — **done** (`ERV.OutputFloor`) | M |
| 16 | ERV: operational risk under the standard approach (business indicator component) — **done** (`ERV.OperationalRisk`; Anhang 5a formulas are images, so BI is an input) | M |
| 17 | ERV: the leverage ratio exposure measure, by component — **done** (`ERV.LeverageExposure`) | M |
| 18 | ERV: the countercyclical buffer weighted by jurisdiction — **done** (`ERV.Countercyclical`) | S |
| 19 | ERV Art. 124–133: the surcharges and rebates of systemically important banks with the parameters of 2027 — **done** (`ERV.SystemicTable`; new finding ERV-Anhang9-1341) | M |
| 20 | ERV Art. 148 ff.: the transitional provisions as dated parameters — **done** (`ERV.Transitional`) | S |
| 21 | `ERV.Software` into `ERV.Capital`: the CET1 after the 2029 deduction feeds the capital ratios — **done** (`ERV.SoftwareCapital`) | S |
| 22 | `ERV.LargeExposurePositions` into `ERV.Concentration`: one function from a list of counterparties and parts to the limit check of each — **done** (`ERV.LargeExposureCheck`) | S |
| 23 | RVV-FINMA Art. 7, 9, 10: trading-book positions under the simplified and the full market-risk approaches — **done** (`ERV.TradingBookPositions`) | M |
| 24 | RVV-FINMA Art. 14: nth-to-default baskets — **done** (`ERV.NthToDefault`) | S |
| 25 | RVV-FINMA Art. 1–2: groups of connected counterparties computed from links (a union-find), proved to partition the counterparties — **done** (`ERV.ConnectedGroups`) | M |
| 26 | KreV-FINMA Art. 3–27: SA-CCR replacement cost and potential future exposure — **done** (`ERV.SaCcr`; Anhang 1 formulas are images, so their results are inputs) | L |
| 27 | KreV-FINMA Art. 85–103: collateral, the simple and the comprehensive approach with haircuts — **done** (`ERV.Collateral`) | M |
| 28 | MarV-FINMA: the simplified standard approach for market risk — **done** (`ERV.MarketRiskSimple`; new finding ERV-Anhang5-6-24) | L |
| 29 | HBEV-FINMA: the boundary between trading book and banking book as a classifier — **done** (`ERV.BookBoundary`) | M |
| 30 | OffV-FINMA: which disclosure tables apply per category and how often — **done** (`OffV.Disclosure`; new finding OffV-FINMA-7-4-CCA) | M |
| 31 | LiqV Art. 17i–17p and the annexes of Art. 17k and 17m: the NSFR as a calculator with ASF and RSF factors, like `LiqV.Outflows` — **done** (`LiqV.Nsfr`; new finding LiqV-Anhang4-equity-6-12) | M |
| 32 | LiqV Art. 23 and the annexes of Art. 23 Abs. 3: the 31–90 day horizon of systemically important banks — **done** (`LiqV.Horizon90`) | S |
| 33 | LiqV Art. 24 and its annex: the securities eligible for systemically important banks and their haircuts — **done** (`LiqV.Horizon90`) | S |
| 34 | LiqV Art. 17a: the LCR in significant foreign currencies — **done** (`LiqV.ForeignCurrency`; new finding LiqV-FINMA-32-4-negative) | M |
| 35 | LiqV Art. 15a–15d: HQLA categories as predicates over an asset description — **done** (`LiqV.Hqla`) | M |
| 36 | `StableDeposits.allocate` into `Outflows.retailLines`: the deposit-insurance cap allocated across clients before the lines are formed — **done** (`LiqV.RetailAllocation`) | S |
| 37 | LiqV-FINMA Art. 44, 45, 48, 49, 51: notice, structured products, early withdrawal, precious-metal accounts, medium-term notes as classifiers — **done** (`LiqV.RetailClassifiers`) | S |
| 38 | LiqV-FINMA Art. 56 Abs. 1: the five conditions for operative deposits as a predicate — **done** (`LiqV.OperativeDerivatives`; new finding LiqV-FINMA-56-2-3) | S |
| 39 | LiqV-FINMA Art. 64: netting of derivative flows per counterparty — **done** (`LiqV.OperativeDerivatives`) | S |
| 40 | LiqV-FINMA Art. 65: rating-downgrade collateral (three notches) — **done** (`LiqV.RatingTriggers`) | S |
| 41 | GwG Art. 6: the triggers of special clarification — **done** (`GwG.DueDiligence`: `mustClarify`) | S |
| 42 | GwV-FINMA: the criteria of higher-risk business relationships and transactions — **done** (`GwG.RiskCriteria`) | M |
| 43 | GwG Art. 2a: politically exposed persons, including the 18-month rule for domestic PEPs — **done** (`GwG.RiskCriteria`) | S |
| 44 | GwG Art. 9b: termination of the relationship after the reporting period, counted with `Time.lean` — **done** (`GwG.Reporting`: `mayTerminate`, `timelyTransmission`) | S |
| 45 | GwV-FINMA: every franc threshold in one parameter table with its source — **done** (`GwG.Thresholds`) | S |
| 46 | FIDLEV: client segmentation details, information duties, key information document exemptions — **done** (`FIDLEG.Fidlev`) | L |
| 47 | FIDLEG Art. 10–14 with FIDLEV: suitability at portfolio level — **done** (`FIDLEG.Suitability`) | M |
| 48 | FIDLEG Art. 74 ff.: ombuds offices, the duty to join — **done** (`FIDLEG.Ombuds`) | S |
| 49 | FIDLEG Art. 53: prospectus review periods, counted with `Time.lean` — **done** (`FIDLEG.ReviewPeriods`) | S |
| 50 | FINIG and FINIV: portfolio managers and trustees, capital, insurance and organisation — **done** (`FINIG.PortfolioManagers`) | M |
| 51 | FINIG: securities firms, capital and categories — **done** (`FINIG.SecuritiesFirms`) | S |
| 52 | KAG: fund types and who may invest in each — **done** (`KAG.FundTypes`) | M |
| 53 | KKV: risk diversification of real-estate funds and other funds — **done** (`KAG.RealEstateFunds`) | M |
| 54 | KKV-FINMA: the technical rules of fund accounting that are numeric — **done** (`KAG.FundRisk`) | M |
| 55 | KAG Art. 118a ff.: the Limited Qualified Investor Fund — **done** (`KAG.LQIF`) | M |
| 56 | FinfraG Art. 135: the minimum price of a mandatory offer — **done** (`FinfraG.MinimumPrice`) | S |
| 57 | FinfraV: the threshold of small financial counterparties as a rolling average — **done** (`FinfraG.RollingThreshold`) | M |
| 58 | FinfraG: trading venues and organised trading facilities, the duties by kind — **done** (`FinfraG.Venues`) | M |
| 59 | FinfraV-FINMA: the numeric rules it adds — **done** (`FinfraG.FinmaNumbers`) | M |
| 60 | FinfraG Art. 41a–41c: the recognition rule for foreign trading venues, before and after the lapse of 2028 — **done** (`FinfraG.ForeignVenues`) | S |
| 61 | FINMAG Art. 33–35: profession bans, disgorgement, publication — **done** (already in `FINMAG.Supervision`: `permitted`, `serious_required`) | S |
| 62 | FINMA-GebV: the full fee schedule — **done** (`FINMAG.FeeSchedule`) | M |
| 63 | Thresholds as parameters (open item 60): the remaining ordinance figures as named parameter records with their source — **done** (`Params`) | M |
| 64 | Delegation bounds (open item 62): prove that an ordinance figure stays within what its act allows — **done** (`DelegationBounds`) | M |
| 65 | One `Bank` record shared by the ERV, LiqV and BankV modules — **done** (`Bank`) | M |
| 66 | Distinct types for francs, basis points and counts, so that a rate cannot be added to an amount — **done** (`Units`) | M |
| 67 | Pfandbriefgesetz and Pfandbriefverordnung (cited by ERV Art. 113 and the LiqV) — **done** (`PfG.Pfandbrief`; the BEG text is in, its custody rules follow in item 68) | S |
| 68 | Bucheffektengesetz, the parts on custody — **done** (`BEG.Custody`) | S |
| 69 | BIV-FINMA (bank insolvency) — **done** (`BankG.Insolvency`, on InsV-FINMA, which replaced BIV-FINMA in 2025) | S |
| 70 | StGB Art. 305bis–305ter, the offences the GwG refers to — **done** (`Penal.MoneyLaundering`; the whole StGB is in the sources) | S |

## B. The law ahead

| # | Item | Size |
|---|---|---|
| 71 | A scheduled job that asks Fedlex for new future consolidations and opens an issue — **done** (`tools/watch_fedlex.py`, `.github/workflows/fedlex-watch.yml`) | M |
| 72 | `consolidate.py`: repealed paragraphs, new articles and renumbering — **done** (`tools/consolidate.py`, with `--selftest`) | M |
| 73 | `consolidate.py`: build and check the French and Italian versions of 2029 too — **done** (`tools/consolidate.py`, `results/built-changes.json`) | S |
| 74 | When Fedlex publishes a version that was built, compare the two and record the differences as a test of the builder — **done** (`tools/builder_test.py`, `data/builder-tests.json`) | S |
| 75 | An alternative world of 2029 in which the Federal Council extends FinfraG Art. 41a–41c — **done** (`FinfraG.ForeignVenues`, `lapseWith`) | S |
| 76 | Consultation drafts as a non-binding «proposed» step, kept apart from adopted law — **done** (`tools/proposed.py`, `SwissLaw/Gen/Proposed.lean`) | L |
| 77 | FINMA's announced circular revisions as dated steps — **done** (`tools/finma_projects.py`, `SwissLaw/Gen/FinmaProjects.lean`) | M |
| 78 | Side-by-side text of each changed provision in the view of the law ahead — **done** (`provisions` in `docs/data/upcoming*.json`, `diffCard`) | M |
| 79 | A timeline per formalized provision: every version and its dates — **done** (`tools/timeline.py`, `SwissLaw/Gen/Timeline.lean`) | M |
| 80 | A check that every in-force theorem names the step whose text the module formalizes — **done** (`tools/check_steps.py`, in the audit) | S |
| 81 | «Valid on»: given a date, the version of every act that applies — **done** (`tools/valid_on.py`, `SwissLaw/Gen/ValidOn.lean`) | M |
| 82 | Generated act structures indexed by date, one Lean value per act — **done** (`tools/dated.py`, `SwissLaw.Gen.Dated`) | L |
| 83 | The ERV changes of 2027 mapped to the formalized rules whose parameters change — **done** (`ERV.Changes2027`) | M |
| 84 | The GwV-FINMA changes of 2027 beyond Art. 56 — **done** (`GwG.FinmaChanges2027`) | S |
| 85 | The FinfraV changes of 2027 — **done** (`FinfraG.RepositoryAccess`) | M |
| 86 | The FINMA-GebV changes of 2027 in `FINMAG.Levy` — **done** (`FINMAG.Levy`, `crossGone`) | S |
| 87 | Every worked example run under the parameters of each step, with the differences reported — **done** (`SwissLaw.StepExamples`, `tools/step_params.py`) | M |
| 88 | CI fails when a quotation of a formalized provision changes in a step until the module is updated — **done** (`tools/check_steps.py`; `LiqV.Nsfr` updated for 2027) | S |
| 89 | Unchanged acts shared between steps instead of generated twice — **done** (`tools/dated.py`) | S |
| 90 | The lag between publication in the AS and the Fedlex consolidation, tracked — **done** (`tools/as_lag.py`) | S |
| 91 | Circulars 2013/7, 2015/2 and 2019/1: each margin number mapped to the provision that replaces it — **done** (`tools/concordance.py`, `data/concordance.json`) | L |
| 92 | That concordance as data, used by the document checker — **done** (`tools/check_document.py`) | M |
| 93 | BV Art. 127 of 2029 (AS 2026 212): its effect on the formalized provisions, recorded — **done** (`BV.Competences`) | S |
| 94 | The dated steps as a calendar file (iCalendar) — **done** (`tools/calendar_ics.py`) | S |
| 95 | The view explains a built consolidation and links to the amending act — **done** (`tools/upcoming.py`, `docs/views.js`) | S |

## C. Structural layer

| # | Item | Size |
|---|---|---|
| 96 | Annexes in the generated structures (Ziffern), so that a module can cite «Anhang 2 Ziff. 14.1 LiqV» in its in-force theorem — **done** (`Act.annexes`, `tools/generate.py`) | M |
| 97 | Annex rate tables extracted as typed data — **done** (`tools/annex_tables.py`, `SwissLaw.Gen.AnnexTables`) | M |
| 98 | `LiqV.Outflows.rate` and `inflowRate` checked against the extracted tables of Anhänge 2 and 3 — **done** (`LiqV.AnnexCheck`) | S |
| 99 | Citations into annexes resolved («Anhang 3 Ziff. 3.1 ERV») — **done** (`tools/annex_refs.py`, `SwissLaw.Gen.AnnexRefs`) | M |
| 100 | Citations of the Basel standards (LEX 30.28, CRE 36.131) resolved against a registry of their sections — **done** (`tools/basel_refs.py`, `SwissLaw.Gen.BaselRefs`) | M |
| 101 | Citations of EU and foreign law as a class of their own — **done** (`tools/foreign_refs.py`, `SwissLaw.Gen.ForeignRefs`) | S |
| 102 | Defined terms in the ordinances («im Folgenden:», definition articles) — **done** (`tools/defined_terms.py`, `SwissLaw.Gen.DefinedTerms`) | M |
| 103 | Term pairs across German, French and Italian — **done** (`tools/term_pairs.py`, `SwissLaw.Gen.TermPairs`) | M |
| 104 | Delegations no ordinance exercises — **done** (`tools/council_tasks.py`, `SwissLaw.Gen.CouncilTasks`) | M |
| 105 | Identical paragraphs across acts — **done** (`tools/same_text.py`, `SwissLaw.Gen.SameText`) | S |
| 106 | Amendment history per paragraph, not per article — **done** (`tools/enrich.py` history per subdivision, `tools/timeline.py`) | M |
| 107 | All consolidations since 2020, not the last three — **done** (`tools/fetch.py --since 2020-01-01`) | M |
| 108 | A typed path in the kernel instead of strings like `"2/c/1"` — **done** (`SwissLaw.Kernel.Path`, `SwissLaw.PathCheck`) | M |
| 109 | `allInForce` checks: faster kernel decision for long lists — **done** (`mergeInForce`, `Act.allInForce_sound`) | S |
| 110 | Deterministic key order in `docs/data/links.json` (the generator reorders it between runs) — **done** (sorted in `tools/enrich.py` and `tools/textchecks.py`; `tools/check_determinism.py`) | S |
| 111 | CI regenerates the generated files from a pinned XML snapshot and compares them — **done** (`tools/snapshot.py`, CI step active once the snapshot is published) | M |
| 112 | The XML snapshot as a release asset with hashes | S |
| 113 | A minimal published SR index (numbers, titles, abbreviations) — **done** (`tools/sr_cited.py`, `docs/data/sr-index.json`) | S |
| 114 | Editorial corrections (Berichtigungen) detected and recorded — **done** (`tools/corrections.py`, `SwissLaw.Gen.Corrections`) | S |
| 115 | Repealed acts kept as structures, for historical citations — **done** (`tools/historical.py`: 29 provisions in 6 earlier texts, 5 read from PDF/A, all resolve) | M |
| 116 | Footnote texts parsed into amendment events with their AS reference — **done** (`tools/amendments.py`: 2432 changes; one adoption day per AS reference; 3 retroactive) | S |
| 117 | Marginal notes (Sachüberschriften) as part of the structure — **done** (`Article.heading`; 2902 notes, the same articles in German, French and Italian) | S |
| 118 | Cross-references inside annexes — **done** (`tools/annex_articles.py`: 453 citations, all in force; finding BankV Anhang 1 Ziff. 22) | S |
| 119 | Lists that continue across paragraphs (Bst. after a sentence) parsed exactly — **done** (`parse_annexes`: points after a sentence; 12 points added; `PathCheck.continued_lists`) | S |
| 120 | A structural diff that recognizes moved and renumbered articles — **done** (`moves.article_moves` in every version diff, none since 2020; BankV 1972 → 2014 concordance, 45 paragraphs) | M |

## D. Findings in the law

| # | Item | Size |
|---|---|---|
| 121 | LiqV-FINMA Art. 56: Abs. 3 cites «Anhang 1a Buchstabe A Ziffer 2 LiqV», Abs. 6 Bst. c «Anhang 1a Ziffer 2 LiqV» — **done** (same point: every numbered point of Anhang 1a is in part A; `annex1a_points`) | S |
| 122 | LiqV Anhang 2 Ziff. 3: no line for secured funding backed by category 1 or 2a assets with counterparties other than the SNB — **done** (no gap: Art. 15e unwinds; but LiqV Art. 16 Abs. 4 and LiqV-FINMA Anhang 1 disagree on central bank funding, finding LiqV-Anhang2-3.1-3.4-snb) | S |
| 123 | LiqV Anhang 2 Ziff. 14.1: whether the rate applies to the commitments or to the difference — **done** (all-or-nothing on the commitments, as written; `LiqV.Lcr.rollover_gap`) | S |
| 124 | RVV-FINMA Art. 19 Abs. 4 Bst. b says «korrigierten Kernkapitals» where the rest of the article says «korrigierten anrechenbaren Kernkapitals» — **done** (finding RVV-FINMA-19-4-b-anrechenbar; `abs4_one_base`, `abs4_two_bases`) | S |
| 125 | Spacing and hyphenation in the 2027 annexes («fällig werden den», «Wertpapierfinanzierungs-vehikeln»), checked against the official PDF — **done** (`tools/textchecks.py --pdf`; both LiqV forms are in the official PDF) | S |
| 126 | Thresholds stated inconsistently («weniger als», «bis», «höchstens») for the same quantity across acts — **done** (`tools/thresholds.py`; finding FINMA-GebV-20-1-zwischen; FINIV's opposite ends are style, not conflict) | M |
| 127 | Amounts and percentages compared across German, French and Italian — **done** (`tools/textchecks.py`, with cited articles; dates still open) | M |
| 128 | Ordinances of 2027 that still cite repealed circulars — **done** (none: no text cites a circular by number or margin number; `tools/concordance.py`) | S |
| 129 | Severity ranking of findings and a triage view — **done** (`tools/explore.py` SEVERITY; filter and order in `docs/findings.html`) | S |
| 130 | Findings that a later version fixed, closed automatically — **done** (`tools/closed.py`; 11 closed by the version of 1 January 2027) | M |
| 131 | The same quantity with different values in two acts — **done** (none: copied wordings differ only in citations; `tools/same_text.py`) | M |
| 132 | Margin numbers of the repealed circulars that no ordinance takes over — **done** (`tools/concordance.py`: 9 of 2015/2's untabled margin numbers are carried all the same, 41 dropped) | L |
| 133 | Ordinance rules without a delegation that covers them — **done** (`results/finma-bases.csv`; 3 of 101 ingress bases give no rule-making power; finding RelV-FINMA-Ingress-BankV-35-4) | M |
| 134 | Abbreviations used before they are introduced — **done** (`tools/textchecks.py`; 3, all from later amendments) | S |
| 135 | Deadlines in the 2027 texts that have already passed — **done** (none new: 9 transitional deadlines carried over; `deadlinesPassed` in `docs/data/upcoming-2027.json`) | S |
| 136 | Second readings of the new findings (`data/verify/`) — **done** (63 of 63 curated findings; enforced by `tools/findings.py`) | S |
| 137 | Findings in a form suited to the publishers' correction channels — **done** (`tools/proposals.py` → `results/proposals.md`) | S |
| 138 | The findings explorer filtered by version and date — **done** (`textSince`; «True on» in `docs/findings.html`) | S |
| 139 | Findings per act and year as a chart — **done** (`docs/media/findings-years.png`, `tools/charts.py`) | S |
| 140 | The «reading adopted» notes of the modules collected as findings of ambiguity — **done** (102 readings, `tools/readings.py`; tags checked one by one) | S |

## E. The document checker

| # | Item | Size |
|---|---|---|
| 141 | HTML and Markdown input — **done** (`tools/check_document.py`: HTML, Markdown) | S |
| 142 | PowerPoint and Excel input — **done** (PowerPoint, Excel; tested with a LibreOffice file) | M |
| 143 | OCR for scanned PDFs, optional — **done** (`--ocr`; untested here, tesseract not installed; scanned pages always named) | M |
| 144 | French and Italian citations («art. 5 al. 2 LBA») — **done** (62 abbreviations from the Fedlex titles; five FINMA ordinances have none) | M |
| 145 | English citations («Art. 5 para. 2 AMLA») — **done** (`data/english-abbreviations.json`) | M |
| 146 | Circular margin numbers mapped to their successor provisions (with item 92) — **done** (closest provision for margin numbers outside the tables, from item 132) | M |
| 147 | A suggested replacement when a citation fails — **done** (subdivision with the closest wording; example in `data/document-example`) | M |
| 148 | Quoted text in a document checked against the provision — **done** (`quoteDiffers`; fragments around «…») | M |
| 149 | An annotated copy of the document (comments in Word, notes in PDF) — **done** (`--annotate`: Word comments, PDF notes) | M |
| 150 | An HTML report with links to Fedlex — **done** (`--html`, links to Fedlex) | S |
| 151 | A folder at once, with a summary — **done** (folders, a line per document) | S |
| 152 | Re-run on a document set when a new step appears — **done** (`--state`: new steps on Fedlex, new and gone findings) | S |
| 153 | Exit codes by severity, configurable — **done** (exit status = worst severity; `--fail-on`) | S |
| 154 | A configuration file: ignore list, document date — **done** (`--config`: date, failOn, ignore) | S |
| 155 | Citations checked against the law on the document's own date — **done** (`--date`: did not exist then, reworded since) | M |
| 156 | A browser version, so that a document never leaves the machine | L |
| 157 | Precision and recall on a labelled set of invented documents — **done** (`tools/doc_score.py`, 81 labelled citations; agrees on all) | M |
| 158 | Fuzz tests of the citation parser — **done** (fuzz test in the self-test; `tools/rng.py`) | S |
| 159 | SR numbers («SR 952.02») recognized as act identifiers — **done** | S |
| 160 | «aArt.» and «nArt.» recognized — **done** | S |
| 161 | Citations of acts outside the project reported with their SR number — **done** (closing list by SR number) | S |
| 162 | Fedlex URLs and ELI identifiers in documents recognized — **done** (Fedlex article links; ELI of the project's acts) | S |
| 163 | Each finding linked to its page in the views — **done** (timeline and diff links per finding) | S |
| 164 | Which provisions a document set relies on most — **done** | S |
| 165 | Which documents of a set each step ahead affects — **done** | S |

## F. Verification and proofs

| # | Item | Size |
|---|---|---|
| 166 | CI runs the document-checker self-test and the upcoming consistency checks — **changed**: the self-test needs the Fedlex cache, so `tools/pipeline.sh` runs it; CI would need a cached copy of the XML | S |
| 167 | Random LCR reports compared between Lean and an independent Python implementation — **done** (`tools/check_independent.py`, Basel formula in exact fractions) | M |
| 168 | Test vectors for `LiqV.Outflows`, `ERV.LargeExposurePositions` and `ERV.Software` — **done** (netting, software, Anhang 2 rates; independent checks) | M |
| 169 | Netting by rank: `offsetFrom` proved maximal among all admissible assignments — **done** (`offsetFrom_maximal`, `greedy_admissible`) | M |
| 170 | LCR monotonicity: more HQLA never breaks it, another outflow line never helps — **done** (`lcr_mono_level2a/2b`, `lcr_anti_outflows`, `lcr_mono_inflows`) | S |
| 171 | Inflows above 75 % of outflows proved irrelevant — **done** (`inflows_above_cap_irrelevant`) | S |
| 172 | The class of a position in several classes proved independent of the order of the candidates — **done** (`outflowClass_rate_perm`, `inflowClass_rate_perm`; the rate, not the class on a tie) | S |
| 173 | Covered-bond and CCP values proved never to exceed nominal or book value — **done** (`coveredBondValue_le`, `ClearingItem.value_le_book`) | S |
| 174 | Look-through: each asset assigned to exactly one counterparty — **done** (`assignees_ne_nil`, `assignees_nodup`, `assignees_forced`) | M |
| 175 | The software deduction and the CET1 ratio of `ERV.Capital` proved consistent — **done** (`counted_once`, `cet1_rate_kept`, `cet1_not_lower`) | S |
| 176 | Mutation tests for the new modules (from 10 mutants to 30) — **done** (33 mutations, all caught; 9 survivors pinned) | S |
| 177 | Mutation tests for the Python tools — **done** (`tools/mutate_tools.py`; 27 of 27 caught; one bug found, «art. 5bis» in French and Italian) | M |
| 178 | A check that every definition has at least one worked example — **done** (`tools/worked_examples.py`, a list that may only shrink; 815 of 1162 reached) | S |
| 179 | A register of every «reading adopted», each with its alternative — **changed**: the register is done (`tools/readings.py`, 58 readings, in CI); the alternatives are 180 | M |
| 180 | Each alternative reading executable, with the cases where the results differ | M |
| 181 | The rounding direction of each rule proved to be the cautious one where the docstring says so — **done** (`*_cautious` theorems in Money, Systemic, OutputFloor, ThresholdDeductions, Software) | S |
| 182 | Quotations in French and Italian checked like the German ones — **done** (`tools/check_quotes.py`; 3 of 3, only three such quotations so far; needs the cache) | S |
| 183 | A second implementation of selected calculators for differential tests — **done** (majorities and capital in `tools/check_independent.py`; `capitalEdges` vectors) | M |
| 184 | A lint for unused hypotheses and unused definitions — **done** (`tools/lint.py`, `tools/Lint.lean`; no unused hypotheses, 98 unused definitions on a shrinking list) | S |
| 185 | Slow theorems reported with their kernel time — **done** (`tools/slow_theorems.py`; on demand) | S |
| 186 | The toolchain pinned by hash in CI — **done** (actions, elan installer and toolchain binaries by hash) | S |
| 187 | Golden numbers for the examples of the new modules — **done** (`tools/golden_examples.py`; 236 figures, all hand-written modules) | S |
| 188 | Dates of entry into force checked against the AS publications — **done** (`tools/as_dates.py`; 2149 agree, 270 staged, 1 error in Fedlex's metadata) | M |
| 189 | Generated texts compared with a second rendering of Fedlex — **done** (`tools/second_rendering.py`; 3 renderer defects fixed, 11 typos of the XML recorded) | M |
| 190 | An independent review of the 2027 modules recorded in `data/verify/` — **done** (`data/verify/modules/`, 18 modules; 30 issues, both of severity 3 fixed, 26 open on record) | S |
| 191 | Tests of the normalization of the quote checker | S |
| 192 | Naming lint: every module has exactly one `*_provisions_in_force` theorem | S |
| 193 | The interbank report of 2027 proved with the positions of the RVV-FINMA | S |
| 194 | The new modules linked to their norms (`models` field), so that coverage counts them | S |
| 195 | Coverage counts per act including the acts ahead | S |
| 196 | A canary CI job on the next Lean release | S |
| 197 | GitHub Actions pinned by commit hash | S |
| 198 | Release tags signed | S |
| 199 | `decide +kernel` replaced where a short proof is clearer | S |
| 200 | A table in VERIFICATION.md of what could go wrong and which check catches it | S |

## G. Command line and API

| # | Item | Size |
|---|---|---|
| 201 | A CLI rule for an LCR report given as lines | S |
| 202 | A CLI rule for a large-exposure position and its limit | S |
| 203 | A CLI rule for the software deduction of 2029 | S |
| 204 | A CLI rule for the deposit-protection payout | S |
| 205 | A CLI rule for FIDLEG client segments | S |
| 206 | A CLI rule for the GwG identification thresholds | S |
| 207 | `--date`: the law of that date | M |
| 208 | A published JSON schema for each rule | S |
| 209 | Batch input as JSON lines | S |
| 210 | An explain mode: the provisions applied, with their quotations and the readings adopted | M |
| 211 | A local HTTP mode | S |
| 212 | A thin Python wrapper | S |
| 213 | The calculators compiled to WebAssembly, so that `docs/calc.js` need not duplicate them | L |
| 214 | CSV input for LCR lines | M |
| 215 | LCR classes mapped to the positions of the regulatory reporting form | M |
| 216 | Error messages that name the missing input | S |
| 217 | Versioned rules | S |
| 218 | `api.html` searchable by article citation | S |
| 219 | `api.json` with links to the source lines | S |
| 220 | The library usable as a Lake dependency with stable namespaces | S |

## H. Views and visualization

| # | Item | Size |
|---|---|---|
| 221 | An LCR calculator with an editor for lines | M |
| 222 | A large-exposure calculator with look-through | M |
| 223 | A software-deduction calculator | S |
| 224 | «What changes for a bank of category n» per step | M |
| 225 | One timeline of all dated steps | S |
| 226 | Built paragraphs marked in the diff viewer | S |
| 227 | An interactive graph of delegations from act to ordinance | M |
| 228 | Coverage per article as a heat map | S |
| 229 | An accessibility review (keyboard, screen reader, contrast) | M |
| 230 | A mobile layout | S |
| 231 | The interface in German, French, Italian and English | M |
| 232 | Permalinks for every view state | S |
| 233 | Print styles | S |
| 234 | Full-text search across all provisions, in the browser | M |
| 235 | The Lean definition shown next to the provision | M |
| 236 | The readings adopted shown in the provision view | S |
| 237 | A narrated walkthrough of the tie of Art. 139b Abs. 3 (open item 95) | M |
| 238 | Large JSON files loaded lazily | S |
| 239 | Offline use (service worker) | S |
| 240 | Charts rendered deterministically (pinned fonts) | S |
| 241 | The video extended with the steps of 2027 and 2029 | S |
| 242 | The composition of an example LCR as a chart | S |
| 243 | Outflow classes of an example report as a flow diagram | S |
| 244 | Explorer filter «formalized» | S |
| 245 | Headless-browser test of every view in CI, failing on console errors | S |
| 246 | FINMA's tasks over time: named by ordinance, circular or neither | S |
| 247 | Theorem statements typeset in the views | S |
| 248 | Each provision linked to its Fedlex ELI, per version | S |
| 249 | Visual regression tests | M |
| 250 | Dark-mode review of the new views | S |

## I. Data and sources

| # | Item | Size |
|---|---|---|
| 251 | `sources/` is at 4,2 MB of the 10 MB soft limit: a plan for compression or for keeping fewer versions | S |
| 252 | Source texts stored compressed, extracted deterministically | S |
| 253 | Provenance of every text file (URL, fetch date, hash) | S |
| 254 | The SQLite file as a release asset | S |
| 255 | A schema for the JSONL files | S |
| 256 | Archived releases with a DOI | S |
| 257 | `CITATION.cff` | S |
| 258 | A note on the status of statute texts (not protected, Art. 5 URG) | S |
| 259 | A data dictionary for `results/` | S |
| 260 | The norms layer exported as annotated Akoma Ntoso | M |
| 261 | An RDF export linked to the Fedlex ELI | M |
| 262 | `fetch.py`: retries with backoff | S |
| 263 | `fetch.py`: a warning when the Fedlex XML schema changes | S |
| 264 | FINMA's consultations watched for new ordinances | S |
| 265 | Past consolidations kept as compact deltas | M |

## J. Languages

| # | Item | Size |
|---|---|---|
| 266 | French quotations in the modules, next to the German | M |
| 267 | Italian quotations | M |
| 268 | The Romansh Constitution | S |
| 269 | Links to Fedlex's unofficial English translations where they exist | S |
| 270 | The language differences of the 2027 and 2029 acts as findings | S |
| 271 | A glossary in German, French, Italian and English | M |
| 272 | A language switch for quotations in the views | S |
| 273 | The rate tables of the French and Italian annexes checked against the German | S |
| 274 | A short README summary in German, French and Italian | S |
| 275 | Abbreviations in all languages for the resolver (GwG, LBA, LRD) | S |

## K. Documentation and contributors

| # | Item | Size |
|---|---|---|
| 276 | A tutorial: formalizing one provision, from quotation to in-force theorem | M |
| 277 | The style conventions (quotations, readings adopted, names) in CONTRIBUTING.md | S |
| 278 | A diagram of the pipeline | S |
| 279 | The Lean conventions (CHF, BasisPoints, rounding) explained | S |
| 280 | What the project is not: no legal advice, no official text | S |
| 281 | Each module ends with its open questions | S |
| 282 | Issue templates: finding, correction, new provision | S |
| 283 | Starter items for new contributors, taken from this plan | S |
| 284 | Decision records for the larger choices (no Mathlib, built consolidations, reading order of PDFs) | S |
| 285 | A one-command environment (container or Nix) | M |
| 286 | The limits of built consolidations explained | S |
| 287 | The changelog drafted from commit messages | S |
| 288 | A status page per act: coverage, findings, steps ahead | M |
| 289 | Worked cases across several acts, with invented parties | M |
| 290 | A summary per module of what is proved, in plain language | M |

## L. Engineering

| # | Item | Size |
|---|---|---|
| 291 | `tools/upcoming.py` split into modules | S |
| 292 | Type hints and a type checker for `tools/` | M |
| 293 | Unit tests for the Python tools | M |
| 294 | One Fedlex XML library shared by `generate.py`, `consolidate.py` and `compare.py` | M |
| 295 | Build time tracked over commits | S |
| 296 | Unneeded imports of generated modules removed | S |
| 297 | A pre-commit hook running the quotation, golden and wording checks | S |
| 298 | The pipeline run twice in CI, outputs compared (determinism) | S |
| 299 | Release automation: tag, build, attach the data | S |
| 300 | This plan reviewed every quarter, items marked as in the 100-item plan | S |

## M. Design changes from the hazard analysis

[HazardAnalysis.md](HazardAnalysis.md) ends with eight actions. Each is mapped
here to the items above that carry it further, with new items where none
existed. Status as of the commit that added this section.

| Action | Status | Items |
|---|---|---|
| 1. Compare content across languages, not only structure | done for cited articles, percentages, francs; 4 new divergences found | 127 (done), 182, 301, 302 |
| 2. General checks of the text on every provision | doubled words and dates done; brackets and quotation marks open | 125, 126, 303 |
| 3. A benchmark of what must and must not be reported | done, 16 cases, in CI | 157, 304 |
| 4. An independent witness | `tools/recite.py`: agrees on 732 of 854 citing articles; found one generator misattribution | 183, 305 |
| 5. Abstention as a tested property | compound words in the document checker's self-test | 157, 166 |
| 6. Evidence whole | new findings quote the deciding words; older excerpts not reviewed | 306 |
| 7. Scrutiny per provision | `scrutiny` in `results/counts.json` | 307 |
| 8. Readings reviewed from the source text | register done, 0 of 58 reviewed | 179 (changed), 180, 190, 308 |

| # | Item | Size |
|---|---|---|
| 301 | Modal verbs compared across languages after the sentences are aligned (the word-level check was dropped: 0 of 10 sampled flags real) — **changed**: bounds of amounts («höchstens» / «almeno») are compared (`tools/textchecks.py`, found KKV Art. 122b in Italian); modal verbs still open | M |
| 302 | The 129 one-sided flags of `results/language-checks.csv` read once, and the checks narrowed by what they show | S |
| 303 | Unbalanced brackets and quotation marks in all three languages | S |
| 304 | Every outside finding that is confirmed added to `data/benchmark/`, and every one that is not, as a case to stay silent on | S |
| 305 | The 122 differences of `results/recite.csv` read and sorted into witness errors and generator errors, until the witness can gate CI | M |
| 306 | Every finding's excerpt checked to contain the words its summary quotes | S |
| 307 | The scrutiny levels shown per act on the site, beside the coverage | S |
| 308 | The 58 readings in `data/readings-review.json` reviewed by someone who did not write the module | M |

## N. From the comparison with lean-ch-law

A second independent project, [lean-ch-law](https://github.com/swissspidy/lean-ch-law),
audits all federal acts for defects in Lean, without modelling what they mean.
Its findings in our 37 acts mostly agree with ours. Three of its points held up
against our sources:
- KKV Art. 122b in Italian bounds from below where the German bounds from
  above (now reported);
- the README named GwV Art. 1a Abs. 2 for what is Art. 1 Bst. ater Ziff. 2
  (corrected);
- KreV-FINMA Art. 50: the German «Artikel 57» and the French «art. 56, al. 2,
  let. a» both lead to the SA-CCR, so the divergence is one of citation, not of
  meaning.

| # | Item | Size |
|---|---|---|
| 309 | Citations into acts not held here (OR, NBG, VAG) checked against the SR index or those acts: BankG Art. 12 Abs. 3 Bst. a and d, FinfraG Art. 23 Abs. 4 Bst. b, FINIV Art. 6 Bst. n, KAG Art. 87 | M |
| 310 | A finding that Fedlex already footnotes («Siehe heute …») marked as known | S |
| 311 | Structural language differences told apart from label markup defects (GwG Art. 12 in Italian has the text of Bst. bbis under a placeholder label) | S |
| 312 | Calibration: planted false findings that the second reading must reject, and a blind random sample of articles to estimate the share of defects the detectors miss | M |
| 313 | A benchmark shared with other projects, keyed by SR number, article, path and language | M |
| 314 | Every site named in the README and the essays checked against the findings record (the README said «GwV Art. 1a Abs. 2» for `1/ater/2`) | S |
| 315 | Findings graded by consequence: the texts differ, a citation is wrong, the meaning differs, markup, known to Fedlex | M |

## O. From other legal systems

From the projects in
[legal-formalization-resources](https://github.com/legalese/legal-formalization-resources)
(HazardAnalysis.md section 8).

| # | Item | Size |
|---|---|---|
| 316 | Exceptions as a structure in the meaning layer, each linked to its override edge; a theorem per module that no two exceptions apply together, its counterexample a finding (after Catala) | L |
| 317 | An isomorphism report per module: quoted subdivisions without a definition, definitions without a quotation | S |
| 318 | Every dated parameter (phase-ins, thresholds) in one table with its date and legal reference, used by the calculators (after OpenFisca) | M |
| 319 | Each calculator states whether it takes the date of the law in force or the date of the facts it applies to | S |
| 320 | A test at both sides of every statutory threshold, with values written from the text | M |
| 321 | Ratchet files of known gaps that fail when a gap is added and when a fixed one is not removed | S |
| 322 | *Assessment* inputs as a type (human determination), counted beside the scrutiny figures (after LegalLean) | M |
| 323 | Questions from a seat (bank, client, FINMA): «may I», «must I», «how much», each a CLI rule with a description (after L4) | M |
| 324 | A disclosure policy: exploitable defects told to the drafting office before publication | S |
| 325 | Rounding and truncation choices entered in the register of readings adopted | S |

## P. From the review of December 2026

A panel review of 115 claims was checked against the tree. The claims that were right and small
are fixed (CHANGELOG); those declined are in [DECISIONS.md](DECISIONS.md) with the reasons; what
is right and still to do is here.

| # | Item | Size |
|---|---|---|
| 326 | The roll-over on 1 January 2027 — **prepared** (`tools/steps.py` names the steps by year and is where a tool asks for a step's date, namespace or file; `tools/rollover.py` does the switch and `tools/rehearse.sh` tries it in a copy of the tree; [REPRODUCE.md](REPRODUCE.md)). Left for the day, as the rehearsal of 14 December 2026 lists it: the «before» side of two theorems (`ERV/Changes2027.lean`, `GwG/FinmaChanges2027.lean`) moves to `Gen.Dated`; 22 quotations of the outgoing wording in 8 modules; the example of `check_document.py --selftest` and the modules of `check_steps.py --selftest`; 56 golden numbers; the prose that says «from 2027»; the texts fetched again and compared | M |
| 327 | The snapshot packed again and published, its `url` set, so that CI runs the pipeline: 29 cache files are not pinned (`historical.json`, a KKV-FINMA version, 27 PDFs), and `historical.py`, `moves.py` and `textchecks.py --pdf` read them | M |
| 328 | `generate.py --selftest` on an inline Akoma Ntoso fixture (bis and ter articles, a repealed range, letters and Ziffern, one failing citation), and the same fixture mutated: with 177 | M |
| 329 | Provisions formalized only against `Gen.Upcoming*` (175, most of RVV-FINMA and LiqV-FINMA) in the timeline; one shared reader of the in-force lists for `proposed.py`, `timeline.py`, `upcoming.py` and `check_steps.py` | M |
| 330 | The risk weights of Anhang 2 ERV (`ERV/RiskWeights.lean`, about 100 cells typed by hand) read from the XML and proved equal cell by cell, as `LiqV/AnnexCheck.lean` does; until then a mutation per row | L |
| 331 | Thresholds typed in more than one module named once: Art. 14 Abs. 3 Bst. a and Art. 73 Abs. 2 GwV-FINMA (and tied to `Thresholds.table`), the 1.5 million and 100 000 of the retail split in three LiqV modules, with an example at each boundary | S |
| 332 | One rule for the `**Finding.**` tag in docstrings: 11 tagged declarations are not in `data/findings.json`, and one registered finding has no tag | S |
| 333 | The explorer on adopted readings: a link to the Lean declaration (the register has module and line), a basis text that does not say «no interpretation involved», and the text of 2027 for the two entries that cite subdivisions the text in force lacks (ERV Art. 100, LiqV Art. 16) | M |
| 334 | A markup supplement that adds a subdivision also gives it its words: StGB Art. 305bis Ziff. 1bis has an empty quotation in `Gen/Norms.lean` because its text stays inside Ziff. 1 | M |
| 335 | A reference fault names the target that failed, not only the whole citation: `article` and `path` in `results/ref-faults.csv` and in the summary (FINMAG Art. 61 Abs. 2 cites 20 provisions) | S |
| 336 | Circular citations whose act is named before the citation (`names.before`), and a count of those left without an act: 10 of 900 are dropped today, 4 of them recoverable | S |
| 337 | The letter of `professionalLetter` among the test vectors, so that the website's letters e, h and i are compared with Lean | S |
| 338 | The trilingual comparison over the versions ahead as well; strict against inclusive bounds across languages («mindestens» / «plus de»); fractions («¾ Prozent») and «Absatz N und» in the quantity and citation readers | M |
| 339 | `upcoming.py` renders the base text itself instead of reading `sources/` before `totext.py` has written it; `annex_tables.py` compares the rates stated in words and the lists of points, not only the numeric rate; `fetch.py --force ABBREV` renews all three languages | S |
| 340 | BV: Art. 196 Ziff. 14 Abs. 4 (2030) and the periods counted from a later act among the transitional deadlines; `UrgentAct.inForce` decidable, with examples at its boundaries; `passed_at_version` tied to `Gen.BV.act.version` | S |
| 341 | A sentence per finding family in CONTRIBUTING saying what puts a finding in it; the scale verdict «half-open» of `results/thresholds.csv` defined in `results/SCHEMA.md` | S |
| 342 | The website's calculators and Act Explorer with SR number, version date and paragraph on each source line, and the models and findings of an article beside it: with 217–219, 236, 244, 319 | M |
| 343 | Footnote wordings of Fedlex that the amendment reader now gets past, as candidate findings: «des BG 14. Dez. 2018» without «vom» (StGB Art. 261bis), «Eingefügt duch» (GwG Art. 2 Abs. 4 Bst. e), «Fassung gemäss des zweiten Satzes gemäss» (KAG Art. 36 Abs. 3), the note printed twice at StGB Art. 216; and in the Italian FinfraV Art. 13 Abs. 1 Bst. a «1 milioni di franchi» | S |
| 344 | The amendment notes still not read (`tools/amendments.py` prints them): instruments cited without a date («Ziff. 3 des Anhangs zum VStrR») and «in der Fassung des BG vom …» (PfG Art. 45) | S |
| 345 | The annex citations of the acts a step brings, checked before the step (`tools/upcoming.py` checks their articles only): LiqV-FINMA Anhang 1 cites «Anhang 3, Ziff. 3.6 LiqV» and «Ziff. 3.7 LiqV», points Anhang 3 LiqV does not have; found by the rehearsal, a finding from 1 January 2027 | S |
| 346 | The source texts of dated versions kept (`sources/dated/`), so that a module of an earlier regime can quote it and `tools/check_quotes.py` finds the words: with 326, where 22 quotations lose their text | M |
