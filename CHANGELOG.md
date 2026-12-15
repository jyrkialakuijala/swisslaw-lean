# Changelog

Versions are tagged in git. Each names the consolidated versions of the source
texts it was built from (`tools/acts.json`).

## Unreleased

**Federal taxes: the VStG (SR 642.21), the StG (SR 641.10) and the DBG (SR 642.11) added**
- **Versions ahead:**
  - The DBG brings its four versions ahead, so there are two new steps, 1 January 2028 and 1 January 2032.
  - The VStG's version of 1 January 2027 is built from AS 2026/748 (published 14 December 2026). It extends the issue window of banks' regulatory debt instruments in Art. 5 Abs. 1 Bst. g and i Ziff. 2 to 31 December 2031.
- **consolidate.py:**
  - An item quoted with only some of its points (Bst. i: «Einleitungssatz sowie Ziff. 2») is now merged, so Ziff. 1 stays. There is a selftest case for this.
  - An introductory sentence is replaced alone only if no items are quoted.
- **Structure:** in DBG Art. 22 Abs. 3 the markup puts Ziff. 2 of Bst. a and c in lists of their own. A point numbered n right after Ziff. n−1 of a letter now continues that letter, so the paths are «3/a/2» and «3/c/2», not «3/2» twice. No other act's structure changed.
- **Ingress citations:** an ingress footnote saying what the cited provisions «correspond to today» («[BS 1 3 …]. Den genannten Bestimmungen entsprechen heute Art. 132 Abs. 2 und 134 der BV», VStG) marks a citation of the Constitution of 1874. Such a citation is no longer checked against the current BV, which removes three false findings.
- **Language comparison:**
  - «8.5 %» (DBG Art. 68, French) is read as 8,5.
  - Citations and amounts are compared only in articles structured alike in both languages. Where the structure differs, the structure finding reports it (StG Art. 17a, French: «c.» run into Abs. 1).
- **Records:** one XML typo (StG Art. 3, «–OG»), and one HTML presentation (StG Art. 10).
- **New findings:**
  - the Italian StG Art. 4 Abs. 2 cites KAG Art. 109 for the SICAF, which is Art. 110;
  - StG Art. 22 skips Bst. j;
  - language structure differences in StG Art. 6, 13, 17a and 46;
  - two expired transitional deadlines in DBG Art. 207.
- **sources/:** 9.86 MB, 98.6 % of the 10 MB soft limit.

**Insurance supervision: the VAG (SR 961.01) and the AVO (SR 961.011) added**
- **The acts:** together 0.5 MB of text.
- **Two citation readings that adding them made visible:**
  - An abbreviation joined to a word by a hyphen names no act: «im Rahmen der SST-Berichterstattung», «EPE-Modellansatz (Art. 41)», «CVA-Risikos». Eight citations in AVO-FINMA, ERV and KreV-FINMA were read as citations of another act; they are now the acts' own, and one false finding against the AVO is gone.
  - A compound ending in the kind of act («des DNA-Profil-Gesetzes») still names one.
- **Language comparison:** «1.5 Prozent» (AVO Art. 121 Abs. 4 Bst. c, a decimal point in a Swiss text) is read as 1,5, not 5.
- **Records:**
  - the XML of AVO Art. 216 (2016–2024) lists paragraphs 8 and 9 twice, recorded in PathCheck;
  - the HTML prints «7–9…» without a space, recorded as reviewed.
- **New findings:**
  - AVO Art. 193 and 216 cite letters of Art. 37 Abs. 2, which the revision moved to Abs. 1;
  - FINIV Art. 6 Bst. n cites VAG Art. 53 Abs. 3, which does not exist;
  - FinfraV Art. 103 Abs. 5 cites AVO Art. 50a–50d, and Art. 50d is repealed;
  - VAG Art. 52m Abs. 6 cites OR Art. 752–760, and Art. 752 is repealed;
  - FINMA circulars 2013/08 and 2017/05 cite repealed AVO Art. 105, 106 and VAG Art. 4 Abs. 2 Bst. i.
- **FINMA tasks:** they now include the VAG's (199 clauses).
- **sources/:** 8.75 MB of the 10 MB soft limit.

**The Federal Act on Administrative Criminal Law (VStrR, SR 313.0) added**
- **The act:** 116 articles; its text is 72 kB.
- **2029 version, built:** AS 2026/663 Anhang Ziff. 6 changes Art. 31 Abs. 1 in French only, applied from the annex table as for the SchKG.
- **Rendering:** its «Unterabschnitt» level (`subchapter`, an element no earlier act used) is now rendered and part of the hierarchy. All 1,237 headings match Fedlex's HTML.
- **Markup supplement:** Art. 29 Abs. 1 Bst. bbis is marked up as an unlabelled item in German and Italian, so it is added from data/markup-supplements.json.
- **Chained citations:** a citation chained to a later one that names another act («falls ein Tatbestand der Artikel 96 Absatz 4, 97 Absatz 2 oder 99 oder nach den Artikeln 14–17 VStrR erfüllt ist», MWSTG Art. 105 Abs. 3 Bst. b) is read as the citing act's own if the provisions are its own and not the other act's. Without this rule, adding the VStrR would have given a false finding.
- **New findings:** VStrR Art. 23 Abs. 1 and FINMAG Art. 50 Abs. 2 cite «Artikel 73–83 VStrR», though Art. 83 is repealed. The Italian XML has Art. 31a Abs. 1 unnumbered.

**The Debt Enforcement and Bankruptcy Act (SchKG, SR 281.1) added**
- **The act:** 407 articles; its text is 0.44 MB.
- **2029 version, built:** AS 2026/663 Anhang Ziff. 5 changes Art. 35 Abs. 1 in French only («supputation» becomes «computation»). Its annex is a layout table without `mod` elements. `tools/consolidate.py` now takes a paragraph's new text from such a table, for the languages an amendment names (`"languages"`, `"table"`). It has a selftest case for this, and the language comparison exempts those provisions.
- **The creditor classes of Art. 219 Abs. 4:**
  - The classes are now a kind of path segment: «4/K2/f» is cited as «Abs. 4 zweite Klasse Bst. f» (`Seg.klass` in `SwissLaw.Kernel.Path`).
  - The markup had made them «Z» points, so every citation of Art. 219 Abs. 4 failed. That would have given eight false findings, in BankG and SchKG.
  - A group with neither number nor heading adds no segment.
- **Citation reading:**
  - «Art. 91 Abs. 1 Ziff. 2 und 275» names Art. 275, not a Ziffer 275 (StGB Art. 323 Abs. 2): below a paragraph too, a number the act has no Ziffer of starts the next article.
  - `cite_path` follows `Path.cite`: a number after a number is a Ziffer («Art. 39 Abs. 1 Ziff. 11», not «Abs. 1 Abs. 11»).
  - explore marks items under a paragraph.
- **Records:** one AS date reviewed. AS 2020 4005 entered into force in stages, and its footnote in SchKG Art. 293a is right.
- **New findings:** the Italian XML tags three letters of Art. 219 as «[tab]», and Art. 39 Abs. 1 uses «OR» and «ZGB» before the act introduces them.
- **sources/:** 8.25 MB of the 10 MB soft limit.

**The Code of Obligations (OR, SR 220) added**
- **Size and versions:** 1,729 articles; its text is 0.87 MB. It comes with its two versions ahead:
  - 1 July 2027, a new step `Upcoming202707`. A step on a day other than 1 January is now keyed by year and month (`tools/steps.py`, `key`).
  - 1 January 2029, built: AS 2026/663 changes only a footnote of Art. 78.
- **Final provisions:** the OR's 18 blocks of final provisions each number their articles from 1. An article there now has the id it is cited by: «3 SchlB 23.3.1962», «2 SchlB XXVI». The label is read from the German heading, so it is the same in French and Italian. The text tools read it the same way: explore, and recite on its own.
- **Citation reading, all acts:**
  - the genitive «des Artikels 1042»;
  - a right or a part of an act before a parenthesis («das Mietrecht (Art. 259d und 259e)») no longer names another act;
  - «Artikel 1170 Ziffer 7» without Absatz names the item of the one paragraph that has it;
  - a list of what a clause repeals («werden aufgehoben: 1. Artikel 159 und 463 des Obligationenrechts»), and a repealed act named with its date in a parenthesis, are earlier law, not checked;
  - «in der Fassung vom 16. Dezember 2005 (Art. 652a)» is a citation of that version.
- **Kernel:** citing a subdivision of a repealed article now reports the repeal, not a missing subdivision (`Article.missingSub`). Three earlier findings now say so (FIDLEV → KAG Art. 24, KKV-FINMA → KAG Art. 128).
- **New findings:**
  - BankG Art. 12 Abs. 3 Bst. a cites the repealed Art. 651 OR, and BankG Art. 39 the repealed Art. 752;
  - BEG Art. 8a cites the repealed Art. 697j Abs. 5;
  - the OR's transitional provisions of 1962 and 2014 cite repealed articles;
  - the French and Italian Art. 1033 are structured differently;
  - the Italian XML puts Art. 644 Abs. 2 outside the article.
- **Records:** one XML typo («Der Bundist», Art. 928b) recorded. The 2023 XML of Art. 361/362 tags its lists as items; this is recorded in PathCheck.
- **Historical citations:** a citation of a version Fedlex has no text of is now listed as unchecked rather than stopping historical.py.
- **Reference findings:** a site with several faulty citations now gives one finding that lists them.
- **sources/:** 7.8 MB of the 10 MB soft limit.

**VAT: the ESTV's flat tax rates by industry (SR 641.202.62) added.**
- **The act:** Fedlex gives the ordinance no abbreviation; the project cites it as SaldoV-ESTV.
- **The table:** `tools/flat_rates.py` reads its 440-row annex into `SwissLaw.Gen.FlatRates`. All 440 rows match Fedlex's HTML table, and its three articles match word for word.
- **`SwissLaw.VAT.FlatRates`:**
  - ten rates from 0,1 to 6,8 %, all below the normal rate;
  - from 3,0 % up, the limit of 108 000 francs of tax (Art. 37 Abs. 1 MWSTG) binds before the 5 024 000 francs of turnover. At 6,2 % («Finanzdienstleistungen», «Treuhandbüro») the method ends at 1 741 935 francs;
  - the approval of the rates of activities with more than 10 % of turnover, activities at the same rate added together (Art. 86 MWSTV);
  - the rate for an activity without an approved one: the next higher approved rate, the next lower only if none is higher (Art. 88 MWSTV), checked for every pair of approved rates;
  - the period's tax, and the option to tax everything at the highest rate.

**VAT: the MWSTG (SR 641.20) and the MWSTV (SR 641.201) added.**
- **Texts and structure:** both acts in force, their earlier versions since 2020, and the MWSTV of 1 January 2027. Every article matches Fedlex's HTML word for word.
- **`SwissLaw.VAT.Basics`:**
  - liability and its thresholds; excluded turnover does not count;
  - an exempt undertaking still owes the tax on more than 10 000 francs of services bought from abroad;
  - the three rates, checked against Art. 130 and 196 Ziff. 14 BV. The 8,1 % normal rate is exactly the constitutional ceiling, and only with the increase that ends on 31 December 2030; from 2031 the ceiling is 8,0 %;
  - the accommodation rate ends on 31 December 2027;
  - the flat-rate limit (5 024 000 francs) and the yearly-reporting limit (5 005 000 francs);
  - the limitation of the right to assess.
- **`SwissLaw.VAT.FinancialServices`:**
  - the services of Art. 21 Abs. 2 Ziff. 19 and their taxable exceptions;
  - no option;
  - the tax on services from abroad, on taxable services only;
  - the input-tax correction for mixed use (Art. 30 MWSTG; Art. 65, 66 MWSTV).
- **11 findings, including:**
  - MWSTV Art. 76 has never been put into force since 2010;
  - MWSTV Art. 165 Bst. b cites the MWSTG of 1999;
  - MWSTV Art. 166c Abs. 1 has a deadline already past;
  - two Italian structure differences.
- **Kernel:** a third status, `notYetInForce`. It covers an article only announced, and letters a note says enter into force later (MWSTV Art. 123 Abs. 2 Bst. a, c, d, f, on 1 January 2027).
- **Generator and act recognition, fixed on the way:**
  - «Bundesverfassung» without «der»;
  - an act in the nominative («das VStrR»);
  - hyphenated names («Arzneimittel-Bewilligungsverordnung»);
  - BV Art. 196 Ziffern;
  - an authority in a list introduction («mit der ESTV», «der FINMA») is no act. This recovers 10 internal BankG and KAG citations;
  - acts named after a citation but unknown to the index stay unattributed instead of taking the act of the basis line;
  - a name and date choose among acts that share a name;
  - one-word names that open a title.

  Four other citations in FIDLEV, HBEV-FINMA, FinfraV and FINMA-GebV were attributed to the wrong act and now are not. Seven more in FINMAG, InsV-FINMA, KKV and StGB are now identified.
- **The doubled-word check:** it accepts «einer einer» («auf einer einer unabhängigen Drittperson … in Rechnung gestellten Miete»).

**An independent review of the modules of 2027 and 2029** (ROADMAP 190).
- Four agents, each given only the modules and the statute texts, read 18 modules. Their records are in `data/verify/modules/`: every provision compared, each issue with severity, defence and status. No figure was found wrong. Four modules are confirmed. The other 14 have 30 issues: 2 of severity 3, 13 of severity 2, 15 of severity 1.
- Fixed:
  - `LiqV.RetailAllocation` no longer counts term deposits of more than 30 days as outflows; they still take their share of the deposit-insurance cap (Anhang 2 Ziff. 1.1 LiqV, Art. 46 Abs. 3 LiqV-FINMA);
  - `ERV.Changes2027` lists the new Anhang 9 Ziff. 2;
  - `collateral_half` proves the bound its docstring states;
  - the docstring of `linked_mixed` has the right count.
- The 26 open issues stay on record.

**The texts of `sources/` compared with a second rendering, Fedlex's HTML** (ROADMAP 189).
- `tools/second_rendering.py` (in the pipeline) reads Fedlex's HTML of each version and compares every article word for word and every heading of the body: 3648 of 3662 articles and all 905 headings agree.
- Three defects of `tools/totext.py` it found are fixed:
  - the headings of the final and transitional provisions of amendments were missing (`proviso`, `transitional`, also `book` and an `unknown` title);
  - a line break (`<br/>`) joined two words (in `generate.py`, so the generated modules gain the space too);
  - tables inside articles ran their cells together.
- The 14 differences left are recorded in `data/second-rendering-reviewed.json`. Eleven are words Fedlex's XML joins and its HTML separates («Inhaltdes Geschäftsberichts», Art. 30 BankV); three are the HTML's own presentation.

**The dates of the amendment footnotes checked against the AS publications** (ROADMAP 188).
- `tools/as_dates.py --fetch` asks Fedlex for the adoption day and entry into force of every AS publication the footnotes cite (`data/as-dates.json`), matched on the typed identifier «AS 2003 1949». The check compares them offline (`results/as-dates.csv`, in the pipeline).
- Of 2420 footnotes, 2149 agree, and 270 give a later entry into force (an act entering into force in stages; Fedlex keeps the first). One differs: Fedlex dates the federal decree on the initiative for a 13th AHV pension (AS 2024 197) 3 March 2023, where the footnote has 17 March 2023. It is recorded in `data/as-dates-reviewed.json`.

**Golden figures of the worked examples** (ROADMAP 187).
- `data/golden-examples.json` records the result of each of the 236 one-line worked examples in 61 hand-written modules. `tools/golden_examples.py` (in the audit) fails when a figure changes, an example disappears or a new one is not recorded.

**A lint for unused hypotheses and unused definitions** (ROADMAP 184).
- `tools/Lint.lean`, run by `tools/lint.py` in the audit, reports a theorem's hypothesis that the proof term never mentions (none) and the definitions nothing refers to. The 98 such definitions are listed in `data/unused-definitions.txt`, which may only shrink.

**A second implementation of the majorities and capital calculators** (ROADMAP 183).
- `tools/check_independent.py` now also counts the 400 popular votes of the vectors under Art. 142 BV. The cantons and the half cantons are read from the text of Art. 1 and Art. 142 Abs. 4 BV. It also classifies the capital positions under ERV Art. 42, 42c, 44 and Anhang 8, layer by layer in exact fractions, with the buffer figures checked against the annex's text. All agree.
- A new vector section, `capitalEdges` (600 positions 1 basis point below, at or above a threshold), checked by `docs/calc.js` and by the second implementation. On it, every misreading tried changes at least two verdicts; on the random positions some changed none. The older sections are unchanged.

**French and Italian quotations checked** (ROADMAP 182).
- `tools/check_quotes.py` now also looks up each straight-quoted French or Italian phrase of three words or more in the hand-written modules in the French and Italian XML of the cache, annexes and versions ahead included: 3 of 3 found. Without the cache (CI) that part is skipped and says so.

**Mutation tests for the Python tools** (ROADMAP 177).
- `tools/mutate_tools.py` (in the pipeline) mutates the document checker, the matcher of moved provisions, the threshold checker, the random number generator, the consolidation builder, the step checker, the scorer and the recall benchmark, one change at a time in a scratch copy, and requires the tool's test to fail: 27 of 27 caught.
- The first run left 12 uncaught; each now has a test. `doc_score.py` and `check_benchmark.py` gained self-tests, `check_document.py` the function `in_force_on`.
- Fixed on the way: French and Italian citations with a Latin suffix («art. 5bis LBA», «art. 3ter cpv. 2 LBCR») were left unread.

**The roll-over prepared** (ROADMAP 326; [REPRODUCE.md](REPRODUCE.md), «When a step enters into force»).
- **Steps named by year.** The first step of `tools/upcoming.json` was `Gen.Upcoming` and `docs/data/upcoming.json`, the later ones `Gen.Upcoming2029`; all are named by year now (`Gen.Upcoming2027`, `docs/data/upcoming-2027.json`, `results/upcoming-2027.csv`), and `docs/data/upcoming.json` lists the steps. A step that enters into force leaves, and no other step is renamed.
- **One reader of the steps.** `tools/steps.py` gives a step's date, namespace and files; `annex_tables.py`, `concordance.py`, `readings.py`, `explore.py`, `textchecks.py`, `dated.py`, `check_steps.py`, `finma_projects.py` and `results.py` ask it instead of naming 2027.
- **`tools/rollover.py`** makes the first step the law in force: versions in `tools/acts.json`, the cached texts, the circulars the step repeals (kept in `data/repealed-circulars.json`, so that `tools/check_document.py` still says by what a cited circular was replaced), the step out of `tools/upcoming.json`, `Gen.Upcoming<year>.<Act>` to `Gen.<Act>` in the hand-written modules. It changes nothing without `--apply` and refuses before the date; **`tools/rehearse.sh`** applies it in a copy of the tree and lists what the pipeline and the build then reject.
- **Found by the rehearsal.** Annex points with a letter were not points: LiqV Anhang 5 Ziff. 5.1a, 6.1a and 6.1b were missing from the structure and from the RSF table of `Gen/AnnexTables.lean`, as were Ziff. 1.1a, 1.6a and 2.1a of the annex of the FINMA-GebV; LiqV Art. 17m Abs. 3 («Anhang 5 Ziffern 5.1 und 5.1a») was read as citing Ziff. 5.1 twice. A chain of annex citations that names the act once («Anhang 4 Ziff. 6.5 und Anhang 5 Ziff. 6.1 LiqV») gives the act to each. The same annex point cited twice at one place is one finding, not a duplicate id.

**A panel review checked claim by claim** (ROADMAP P; [DECISIONS.md](DECISIONS.md)). Of 115 claims about 60 were right. Fixed here:
- **Amendment footnotes.** `tools/amendments.py` reads one change per instrument where a sentence names several («Bereinigt gemäss … (AS 2013 607), … und …»: four annex notes held 12 instruments in 4 rows, each pairing the first adoption day with the last entry into force), keeps the repeal beside an editorial correction (StGB Art. 363), parts «Ursprünglich: Anhang 1.» from the change after it, and gets past «des BG 14. Dez. 2018», «Eingefügt duch», «Beilage Ziff.», «Fassung gemäss BRB» and repeals by vote. 2389 changes become 2432; the notes that name a change and are still not read are printed (6). `tools/enrich.py` builds the history from the same reader: 128 of its 2181 events had paired the first sentence's instrument with a later sentence's entry into force; there are now 2321.
- **Citations.** A figure dash (U+2012, «Artikel 125‒141 des Finanzmarktinfrastrukturgesetzes») was not a range separator, so KAG Art. 45 and FinfraG Art. 93 Abs. 2 Bst. g each held a false internal reference in the generated structure. «Art. 12 Abs.» at the end of a unit no longer raises in the document checker. A second «Artikel» inside a preamble's list no longer doubles its delegations (1,392 become 1,388). «let. c» in the bases of circular 2018/3 is read as «Bst. c». `generate.py` stops on a missing XML.
- **Headings.** The «*» after 24 BV headings (the mark of a transitional provision) is no part of the heading.
- **Timeline.** «…» against «...» and the BV's closing line («Datum des Inkrafttretens: 1. Januar 2000»), which Fedlex attaches to whichever Ziffer is last, no longer count as changes of wording: BV Art. 128, 140 and 197 had `since` dates from them. `results/timeline.csv` says of each text row whether the version is earlier, in force or ahead.
- **Language checks.** «50 Millionen Franken» is no longer 50 francs, «Prozentpunkt» no longer a percentage, «Absatz 1 15 000 Franken» is 15 000: 162 flags for reading become 144. Singular «Milliarde» in the threshold scales; `results/thresholds.csv` gives the date of the version, not «now».
- **Readings.** Two notes wrapped after «Reading» were missed, and three swallowed the list items after them: 100 readings become 102. Findings on BV Art. 196 and 197 cite «Ziff. 15», not «Bst. Z15»; the explorer dates a provision adopted by vote from the vote.
- **Defined terms.** «L‑QIF» with a non-breaking hyphen and «L-QIF» are one term.
- **BV-141-urgent-short.** The literal reading of Art. 141 Abs. 1 Bst. a is now a function of its own (`BV.Logic.literalReferendum`), and the theorem proves that it and the reading adopted differ for exactly the urgent acts valid for one year or less. Before, it evaluated one model on two different acts.
- **Lean.** Art. 44a ERV stood twice, and the mutation aimed at the copy no rule used: one definition, with its thresholds tested at their boundaries. `BV.Competences` imports the one module it needs. Docstrings: the BV's version date in two modules, FINMA's powers under Art. 92d Abs. 5 and Art. 112 Abs. 2 ERV as left out, the 2029 date of the software rule, RVV-FINMA as of 2027.
- **Site and charts.** `api.json` printed `BasisPoints` for every `Nat` (281 statements); the video cut off 25 of 41 acts; a bar of the findings chart ran into the next panel; the heatmap's white numbers and the dark mode's red failed WCAG AA.
- **Documents.** REPRODUCE (`--since 2020-01-01`, updating an act in three languages), CONTRIBUTING (the tag of a reading, the checks before a pull request), README (the build takes minutes, not seconds), the texts built for 2029 say in their header that Fedlex has not published them.

**Worked examples, cautious rounding, slow theorems, a pinned toolchain** (ROADMAP 178, 181, 185, 186).
- `tools/worked_examples.py` (in the audit) counts the definitions an `example`, `#guard` or `#eval` reaches, directly or through a definition that uses them: 815 of 1162. The other 347 are listed in `data/worked-examples-missing.txt`, and the list may only shrink, so a new rule without a worked example fails the audit.
- Where a module says it rounds in the cautious direction, a theorem now proves it against the exact amount: `rateOfCeil`, the ppm amounts of ERV.Systemic, the output floor, the threshold deductions, and the prudential amortisation of software.
- `tools/slow_theorems.py` profiles every module and lists the slowest declarations. The library takes 1221 s on steps over half a second, the language-variant checks of `Gen/TermPairs` 239 s of it. It runs on demand and writes nothing into the repository.
- CI pins the actions by commit, the elan installer by SHA-256 of v4.5.0, and the `lean` and `lake` binaries of the toolchain by SHA-256.

**33 mutations** (ROADMAP 176). `tools/mutate.py` gains 23 mutations in the modules added since the first round: LCR caps and haircuts, the NSFR floor, outflow rates, software, covered bonds, CCP margins, look-through, capital layers, operational risk, licence capital, cash thresholds, derivatives and offer thresholds, and others. Nine survived at first, so nothing pinned them.
- The four in rules now have worked examples from the statute: the stand-alone NSFR floor of 0,8, Anhang 2 Ziff. 5.7 and 8.1.4 on a million francs, a bankruptcy-remote margin, and the 2 % look-through threshold of category 3.
- Five constants no rule uses yet are pinned to the statute's figure (the countercyclical cap, the corporate fine cap, the sandbox cap, FINMA-GebV's flat base, the seven-day payout deadlines).

All 33 are now caught. VERIFICATION.md lists the round and the independent vector checks.

**Maximal netting, vectors checked by other methods** (ROADMAP 167–169).

`ERV.Positions` proves that the netting of RVV-FINMA Art. 12 offsets as much as any admissible netting can (`offsetFrom_maximal`), and that it is itself admissible (`greedy_admissible`). So the net position of Art. 11 is the least any admissible netting leaves. An admissible netting gives each rank's shorts at most their amount and at most the longs of their own and more senior ranks not yet used.

The Lean test vectors gain three sections: random nettings, software assets and every outflow rate of Anhang 2 LiqV (2027); the earlier sections are unchanged. `tools/check_independent.py` (in CI) recomputes them by other methods:
- the nettings by the min-cut formula;
- the software deduction and weighting in exact fractions, each within a franc;
- the outflow rates against `data/liqv-anhang2-2027.json`, a transcription an agent made from the statute without seeing the Lean (65 of 65 agree);
- the 600 random LCR cases by the Basel standard's formula of two adjustments in exact fractions: HQLA within 1.94 francs, net outflow within 0.75, every verdict the same.

**LCR monotonicity, the inflow cap, classes in any order, bounded values, look-through, software and CET1** (ROADMAP 170–175).

`LiqV.Ratios`:
- more HQLA of any category never breaks the LCR (`lcr_mono_level2a`, `lcr_mono_level2b`, with the existing `lcr_mono_level1`). Category 2a can crowd out 2b under the 40 % cap, but never by more than it adds;
- another outflow line never helps (`lcr_anti_outflows`), and more inflows never hurt;
- inflows above 75 % of outflows are irrelevant (`inflows_above_cap_irrelevant`), and below the cap every franc counts.

`LiqV.Outflows`: the rate of a position in several classes does not depend on the order of the candidates, for outflows (Art. 16 Abs. 4) and inflows (Abs. 6), under any permutation. On a tie the class named may differ, not its rate.

`ERV.LargeExposurePositions` (RVV-FINMA):
- a covered bond's value never exceeds its nominal value; a qualifying one is at most a fifth of it, plus a franc of rounding;
- an item at a central counterparty never exceeds its book value;
- the look-through assignment never offers an empty or repeated choice, so each asset is counted once. Where the bank has no choice it has exactly one, and an identified asset never goes to «unbekannter Kunde».

`ERV.SoftwareCapital`:
- each franc of software is either deducted or risk-weighted, under either rule;
- the rule of 2029 never lowers CET1;
- every CET1 ratio of at most 100 % met under the full deduction is met under the rule of 2029: the minimum, and every buffer or target too.

**Document sets, a labelled set, fuzz tests, links into the views** (ROADMAP 152, 157, 158, 163–165).

For more than one document, the checker's report closes with:
- the provisions the set relies on most;
- for each step ahead, the documents it affects and how.

`--state FILE` keeps a run's findings outside the repository. The next run says whether Fedlex lists a new step or act ahead, and which findings are new or gone.

`tools/doc_score.py` scores the checker on three invented documents in `data/document-labelled/`. An agent wrote them and labelled their 81 citations from the statute texts alone, without the checker. Precision and recall are 1.00, on ordinary citations; the README says what this does not show.

The self-test fuzzes the parser with 400 random lines from `tools/rng.py` (xoshiro256** seeded through splitmix64, checked against reference values); 7500 lines over five other seeds raised nothing.

Each finding in the explorer links to its provision's timeline and to the article's last change in the views (`views.html#timeline/BankV:42b:1`, `#diffs/BankV:42b`).

**Folders, severities, a configuration, the document's own date; SR numbers, aArt./nArt., Fedlex links** (ROADMAP 151, 153–155, 159–162). The document checker:
- reads a folder whole, recursively, with a closing line per document: its citations, how many need a look, and the worst severity;
- exits with the worst severity found (3 high, 2 medium, 1 low, 0 none); `--fail-on` sets the lowest that counts;
- takes the date, the threshold and an ignore list from a JSON file (`--config`);
- with `--date`, also checks each citation against the version in force on the document's own date. A document of 2021 citing Art. 42b Abs. 1 BankV or Art. 71b ERV cites provisions that did not exist then; a provision reworded since is flagged for review.

The parser also reads:
- an SR number in place of the abbreviation («Art. 42b Abs. 1 SR 952.02», «SR 952.06, Art. 14»);
- a link to an article on Fedlex («…/eli/cc/2014/273/de#art_42_b»);
- «aArt.» (the former text: reported, not checked);
- «nArt.» (the new text: checked against the versions ahead).

Citations of acts outside the project close with a list of which acts they are, by SR number.

**Quotations, annotated copies, an HTML report** (ROADMAP 148–150). The document checker compares a quotation right next to a citation («Art. 6 Abs. 1 GwG lautet: «…»», «„…“ (Art. 6 GwG)») with the cited provision, fragment by fragment around «…». A quotation that is not the text in force is reported as `quoteDiffers`, with the version whose text it is where a cached version has it. `--annotate DIR` writes annotated copies. In a Word file each finding becomes a comment on the paragraph that cites; a footnote's finding goes on the paragraph with the footnote's mark, and an existing comments part is extended. In a PDF each finding becomes a note in the page margin. A copy LibreOffice made from the example opens with its comments. `--html FILE` writes the report as one page, each provision linked to its article on Fedlex. Like the other outputs, these refuse a path inside the repository. The example document has a quotation that is not the text, and the self-test builds a Word, a PDF and an HTML report.

**English citations, margin numbers outside FINMA's tables, suggested replacements** (ROADMAP 145–147). The document checker reads English citations («Art. 5 para. 2 let. a AMLA», «Articles 3 and 4 of the BankA») with the short titles of Fedlex's English translations (`data/english-abbreviations.json`: 19 from Fedlex's metadata, four from the translations). A margin number of a replaced circular that FINMA's concordance table leaves out is now answered with the provision of 2027 that holds most of its words. For example, «FINMA-RS 2015/2 Rz 396» is taken over by Art. 96 Bst. c LiqV-FINMA, all of its words. A failing citation gets a suggestion where the words it cited still stand: the subdivision with the closest wording, in the act or in an act new on that date, by the matcher of `tools/moves.py`. «Art. 71b Bst. d ERV» fails on 1 January 2027, and its wording is then in Art. 71b Abs. 1 Bst. d. The invented example document has a case of it.

**Readings adopted as findings; more document formats and languages** (ROADMAP 140–144). Each of the 100 «Reading adopted» notes in 58 modules now names, in brackets, the provision whose wording it interprets («Reading adopted [ERV Art. 22 Abs. 1 Bst. a]: …»), and the pipeline stops at a note without one. Each provision was checked against the module and the source, and a third of the first guesses were corrected. `tools/readings.py` turns each note into a finding of ambiguity (wording, `-adopted-`, severity medium), anchored in the text of 2027 where the provision is new then. These findings are left out of `results/proposals.md`, since an ambiguous text is not a wrong one. The document checker (`tools/check_document.py`) now also reads PowerPoint (slides and speaker notes), Excel (every text cell, «Blatt!B7»), HTML (block elements) and Markdown (links, code marks, emphasis and tables removed). It names the PDF pages without a text layer, and reads them by OCR with `--ocr` where tesseract is installed. It also reads French and Italian citations («art. 5 al. 2 let. a LBA», «art. 3 cpv. 1 LBCR»), rewritten in German form with the 62 French and Italian abbreviations the Fedlex titles give.

**Findings by date** (ROADMAP 138, 139). Each finding in the explorer now carries `textSince`: the day the cited provision got its present wording. That is the latest amendment of it or of a provision containing it (amendment notes), never before the act's entry into force (`jolux:dateEntryInForce`). «True on» filters the findings to those true of the law on a day: the wording was in place, and no version in force by then had closed the finding. There are shortcuts for today, 2027 and 2029, and the day is kept in the URL. New chart `docs/media/findings-years.png`, by act and year: of today's 171 findings, 38 were true on 1 January 2010, 126 on 1 January 2020, and 160 remain in 2027. The date is that of the citing words, not of a cited target that went away later.

**Passed deadlines in 2027, second readings, corrections to propose** (ROADMAP 135–137). `tools/upcoming.py` now lists the deadlines that have passed by each step's date in the acts that change (`deadlinesPassed`). No amendment of 2027 writes one; the nine there (BankV Art. 69, ERV Art. 148b, FinfraV Art. 129 and 133) are transitional deadlines carried over unchanged, eight of them still in 2029. Every curated finding has its second reading (36 confirmed, 27 corrected), and the pipeline refuses one without. New `tools/proposals.py` writes `results/proposals.md`: the open wording, reference and numbering findings, grouped by the body that can correct them. 21 go to Fedlex, where the official PDF is right and only the XML wrong; the rest go to the issuer (Federal Assembly 21, Federal Council 29, FINMA 15). Each comes with SR number, version, provision and finding id.

**FINMA ordinances without a delegation; abbreviations before their introduction** (ROADMAP 133, 134). `tools/finma_tasks.py` classifies each of the 101 provisions the ingresses of FINMA ordinances name as their basis (`results/finma-bases.csv`). 87 hold a delegation to FINMA, three sit in an article that does, four apply another act «sinngemäss» and four are outside the project. Every basis line of an article names an act its ingress names too. Three give FINMA no power to make rules, and the kernel checks the list (`Gen.FinmaTasks.ingress_without_delegation`): KAG Art. 128 Abs. 2 (KKV-FINMA, repealed, already a finding), KAG Art. 138 Abs. 3 (InsV-FINMA, orders in bankruptcy), and BankV Art. 35 Abs. 4 (RelV-FINMA). The last is a power to demand sub-group accounts in the single case, which no provision of the ordinance uses, and it was superfluous from the consultation draft on (new finding RelV-FINMA-Ingress-BankV-35-4, second reading: corrected). The clause detector now also reads the passive («werden von der FINMA geregelt»), the full name «Eidgenössische Finanzmarktaufsicht (FINMA)» and a «Sie» that continues a FINMA paragraph, and it leaves out orders («Verfügungen», «Einsetzungsverfügung»): 153 clauses instead of 141. `tools/textchecks.py` finds abbreviations used before the provision that introduces them. It finds three, each in a provision a later amendment wrote: LiqV Art. 9 Abs. 1bis «BankV» (inserted 2020), FINIG Art. 32 «SICAV» (amended 2024) and FinfraV Art. 58g Abs. 1 «OR».

**Margin numbers no ordinance takes over** (ROADMAP 132). `tools/concordance.py` now compares each margin number that FINMA's concordance tables leave out with every provision of 2027 that could take it over: the new FINMA ordinance, the Federal Council's ordinance it implements, and the annexes in windows of 80 words. It records the provision with the largest share of the margin number's content words, never the circular's text. Of circular 2015/2's 86 margin numbers outside the table, nine are carried all the same: Rz 6 (LiqV-FINMA Art. 2 Abs. 2), 130 (Art. 24, restated positively), 166.1 (Art. 29 Abs. 3), 171 (Art. 30 Abs. 2), 199.4 (Art. 47 Abs. 4 Bst. b), 325.1 (Art. 31 Abs. 4), 396 (Art. 96 Bst. c, almost word for word), 172 and 283 (LiqV Anhang 2). Sixteen are partly carried, 41 have no counterpart and 20 are too short to compare. None of 2013/7's nine is carried, and 2019/1 has no text for its eight. `results/concordance.csv` has the closest provision and share for each.

**The same quantity with another value** (ROADMAP 131). Quantities the acts define more than once were compared: the 10 % of a qualifying participation (BankG, BankV, GwV, FINIG, FINIV, KAG, FinfraG, AOV), the notification thresholds of 20, 33 and 50 % (BankG, FINIG, FinfraG), cash and value thresholds. They agree. Fines and fees differ by offence and are left to the penal modules. Generally: `tools/same_text.py` now classifies each number in which two near copies of a wording differ, as a citation (after «Artikel», «Absatz», «Buchstabe» …), a quantity (before «Prozent», «Franken», «Tage» …) or another number. Of the 114 near pairs, 14 differ in a number, 18 times, and every one is a citation adapted to its act (`results/near-text.csv`): no copied wording states another value.

**Findings closed by a later version** (ROADMAP 130). `tools/closed.py` reads each finding at the place it cites, in today's text and in the version Fedlex already has for a later date (`tools/upcoming.json`). A finding is closed when none of the words its summary quotes, and today's text contains, are left there; when the provision is repealed; or, for differently structured language versions, when the later versions have the same subdivisions. An annex finding is read in the annex its summary names. Findings that argue without quoting stay open, since whether new wording cures them needs a reading. Eleven close on 1 January 2027: ERV Anhang 9 Ziff. 2, whose headings and top bucket now meet at 1591 billion («bis zu 1591 Milliarden», «G4 ≤ 1591»), and ten Italian texts of FinfraV and LiqV that now mark their paragraphs as the German does. They stay in the record with their status and the closing version (`results/findings.csv`), and the explorer lists them last, with a status filter.

**Severity and triage** (ROADMAP 129). Every finding now has a severity from a short table of rules in `tools/explore.py`; the first rule that matches decides, and the page shows it. «High» means the finding can change a legal result: logic findings (cases left open, contradictions, odd results), citations that lead to the wrong provision, and language versions that differ on a number or a cited article. «Medium» means the text misleads but a careful reader gets the result right: ambiguous wording, numbering, imprecise citations, outdated names. «Low» covers spent deadlines and editorial slips. The findings explorer lists the findings most severe first, filters by severity, and names the rule behind each. Of 167 findings: 86 high, 29 medium, 52 low.

**No ordinance cites a replaced circular** (ROADMAP 128). On 1 January 2027 the RVV-FINMA replaces circulars 2013/7 and 2019/1, and the LiqV-FINMA replaces 2015/2. `tools/concordance.py` now reads all 271 cached texts (in force, from 2027 and earlier versions; German, French and Italian) for a citation of a circular by number («Rundschreiben 2015/2», «FINMA-RS 15/2», circulaire, circolare) or by margin number. There is none: the ordinances speak of circulars only in general (FINMAG Art. 7, FINMAG-V). A citation of a replaced circular in a text of 2027 would now stop the pipeline. The converse, citations in the circulars that stay, read against the texts of 2027, was already in `tools/upcoming.py`.

**Scales of amounts whose bands do not meet** (ROADMAP 126). `tools/thresholds.py` (→ `results/thresholds.csv`) reads every set of sibling items that bound the same amount in francs, in force and from 2027, and counts how many bands contain each boundary. Fee ranges and marginal tariffs (FinfraV Art. 117 Abs. 2, «für den Teil zwischen …») are not scales. All 19 scales meet except FINMA-GebV Art. 20 Abs. 1 Bst. a, b and g: «mindestens 50 Millionen», «zwischen 5 Millionen und 50 Millionen», «weniger als 5 Millionen». Read with both ends, 50 million falls in two bands; read without, 5 million in none. Only the half-open reading works (`FINMAG.FeeSchedule.fund_only_halfOpen`). Finding `FINMA-GebV-20-1-zwischen`, with a second reading: reasoning settles it (the express «mindestens» displaces the end of «zwischen»), and the French and Italian of Art. 19a use between inclusively. FINIV draws the line of ten posts and 5 million twice with opposite ends (Art. 23 Abs. 3 Bst. a, Art. 37 Abs. 5; `ten_posts_both_sides`, `five_million_neither_side`). The second reading rejected that as a finding: different licence holders, a discretionary «insbesondere», and «oder» tests that are no partition anyway. It is recorded as style.

**Hyphens and split words, checked against the official PDF** (ROADMAP 125). `tools/textchecks.py` now reads the German annexes as well as the articles, in force and from 2027. It finds hyphens left from line breaks inside words, where the joined word is written elsewhere or the lowercase tail ends other compounds (English loans, «nicht-» compounds and «öffentlich-rechtlich» are exempt). It also finds participles split by a space, with a narrow pattern, since a general one flags correct German. `--pdf` fetches the official PDF of each version, finds each form by the words around it, and records in `data/typography-pdf.json` whether the print has it mid-line, only at a line end, or writes the word whole. The result is 29 mechanical findings. The two of LiqV Anhang 2 are in the print too, in force and from 2027: «Wertpapierfinanzierungs-vehikeln» (Ziff. 9.3 writes the word without the hyphen) and «fällig werden den Beträge». So are «Finanzin-strument» (BEG), «Risi-kokontrolle» (FINIV-FINMA) and «Spar-gelder» (OffV-FINMA). Thirteen, among them «ein-schliesslich» (FINIG Art. 24) and «Körperschaf-ten … behan-delt» (KreV-FINMA Anhang 3), are whole in the print, so the hyphen came in with the XML. The findings explorer now places items numbered directly under an article (StGB Art. 323 Ziff. 1).

**LCR rollover commitments** (ROADMAP 123). LiqV Anhang 2 Ziff. 14.1 gives 100 % if the difference between the commitments and half the inflows of Anhang 3 Ziff. 5.1 and 5.2 is positive, 0 % if it is negative. Under Art. 16 Abs. 3 the rate weights the whole position: one franc above the threshold brings the whole commitment in (`LiqV.Lcr.rollover_cliff`), where Basel (LCR, January 2013, para. 133) counts only the difference. Past the threshold the two readings differ by exactly half the inflows (`rollover_gap`); they agree only below it or without inflows (`rollover_readings_agree`). A difference of exactly zero has no rate in any language. Only the Italian says the inflows are contractual. Finding `LiqV-Anhang2-14.1-rollover-cliff`, with a second reading.

**Secured funding in the LCR; RVV-FINMA Art. 19 Abs. 4** (ROADMAP 122, 124). (122) LiqV Anhang 2 Ziff. 3 has no line for secured funding backed by category 1 or 2a assets. That is not a gap: Art. 15e Abs. 1 unwinds it and Art. 16 Abs. 7 takes it out of the outflows (`LiqV.Lcr.secured_unwound_or_covered`). Transcribing the lines showed one overlap: funding from the SNB backed by 2b meets 3.1 (0 %) and 3.4 (50 %), which does not exclude the SNB. Art. 16 Abs. 4 LiqV gives the higher rate, 50 %, whereas LiqV-FINMA Anhang 1 (2027) gives funding from the SNB or another central bank 0 % for 2b and non-HQLA collateral, as Basel does. The kernel proves that the two ordinances disagree in exactly three cases (`secured_levels_disagree`); finding LiqV-Anhang2-3.1-3.4-snb. The second reading rejected the first draft's claim that 3.1 prevails as the specific rule, and the finding was rewritten. (124) RVV-FINMA Art. 19 Abs. 4 Bst. b says «korrigierten Kernkapitals» where Bst. a and the rest say «korrigierten anrechenbaren Kernkapitals»; the French drops the word too, the Italian keeps it. It is the only bare form in the German texts. The kernel shows that two bases would leave a stake under neither letter (`ERV.Positions.abs4_two_bases`) and that one base splits the case exactly; finding RVV-FINMA-19-4-b-anrechenbar, second reading confirmed.

**Moved and renumbered provisions** (`tools/moves.py`, `SwissLaw.Gen.Moves`, `compare.article_changes`, ROADMAP 120). Version diffs now recognise an article whose words reappear under a new number as `moved` (with `from` and `to`; the diff page shows it). No article of the project's acts has moved between two consolidations since 2020: Swiss amendments insert «28a» and keep «Aufgehoben». Provisions move when an act is replaced. `tools/moves.py` matches the paragraphs of a replaced act with those of its successor, one to one, at a similarity of at least 0.7. Below that, pairs share boilerplate rather than content. 45 of the 157 paragraphs of the Bankenverordnung of 1972 reappear in that of 2014. Art. 7 was split into Art. 9 and 10, and Art. 5 Abs. 2, which ABV-FINMA still cites, is now Art. 19 Abs. 2. The kernel checks every pair against the old structure and the act in force. `pdf_structure` now joins words hyphenated at a line end. A self-test (renumbered article, split article) runs in the audit. Writes `results/moves.csv`.

**LiqV-FINMA Art. 56: the two citations of Anhang 1a LiqV mean the same point** (`SwissLaw.LiqV.Operative.annex1a_points`, `annex1a_point2_in_force`, ROADMAP 121). Abs. 3 cites «Anhang 1a Buchstabe A Ziffer 2 LiqV», Abs. 6 Bst. c «Anhang 1a Ziffer 2 LiqV»; the French («let. A, ch. 2» / «ch. 2») and Italian texts differ in the same way. With the parts of Anhang 1a now read (ROADMAP 119), the kernel lists its points in the LiqV of 2027: part A with every numbered point, then parts B and C, a sentence each. «Ziffer 2» without the letter can name only «Buchstabe A Ziffer 2». The two forms are a difference of style, not of meaning, and both points are in force. The space in «1<i>a </i>» in Abs. 3 lies inside the italic markup and is not in the printed text.

**Lists that continue after a sentence** (`generate.parse_annexes`, `PathCheck.continued_lists`, ROADMAP 119). The XML of the articles has no lists split by a sentence: the only paragraphs after a list stand in the final provisions of BV and StGB, outside the articles. The annexes have them. In KKV-FINMA Anhänge 1–3 the top points «1. Vermögensrechnung und Bilanz», «2. Erfolgsrechnung», «3. Anhang» are paragraphs between the numbered items. In LiqV Anhang 1a the parts «B.» and «C.» are paragraphs after the points of part A, which opens the list. A paragraph «N. …» is now a point when points N.x follow. A paragraph or list introduction «A. …» is a part when the parts run from A. That adds 12 points: A–C in LiqV Anhang 1a and 1–3 in each KKV-FINMA annex. Nothing else changes. The kernel checks both annexes.

**Citations of articles inside annexes** (`tools/annex_articles.py`, `SwissLaw.Gen.AnnexArticleRefs`, ROADMAP 118). The words of the annexes are read with the generator's citation parser. That gives 453 citations of articles in the annexes of 27 acts, into 31 acts of the project; 49 more cite acts outside it. A citation with no act named, or a bare parenthetical in a table («(Art. 13 Bst. c)» in ERV Anhang 4), cites the annex's own act. The kernel proves that every one names a provision in force. `annex_refs.annex_texts` now puts a space after each table cell and point, so «Absätze 1–4» no longer runs into the next point «3.1»; the annex-point results are unchanged. New finding BankV-Anhang1-22-de-range-a (wording, reading, second reading confirmed): BankV Anhang 1 Ziff. 22 writes «Artikeln 734, 734a a 734f OR» with the Italian range word in the German text. It came in with the PublG adaptation in force from 23 January 2023, and RelV-FINMA quotes it with the same slip.

**Marginal notes in the structure** (`Article.heading`, `tools/headings.py`, `SwissLaw.Gen.Headings`, ROADMAP 117). Each article's Sachüberschrift is now a field of its structure in the generated acts: 2902 of 3847 articles have one, and the rest stand under a section heading. The field defaults to empty, so other structures (dated versions, historical texts) are unchanged. `tools/headings.py` sets the French and Italian marginal notes beside the German one. The kernel proves for every act that the three texts give a note to the same articles, in the same order. Writes `results/headings.csv`.

**Amendment footnotes read in full** (`tools/amendments.py`, `SwissLaw.Gen.Amendments`, ROADMAP 116). Every amendment footnote in articles and annexes becomes one event per change: 2389 events. A footnote recording an insertion and a later new wording gives two. Besides insertions, new wordings, repeals and votes, it reads terms replaced throughout (41), restated penalties (17), renumberings and clean-ups. Each event has the part concerned («Zweiter Satz»), the provision of the amending instrument («Anhang Ziff. 4»), the instrument (BG, V, BB, V der FINMA or a named act) with its adoption day and short title, the entry into force, and every AS and BBl reference. The kernel proves that the 238 AS references each carry one adoption day wherever they are cited, that no instrument appears in an AS volume older than its adoption, and that exactly three changes take effect before adoption: the FINMA-GebV amendment of 25 March 2009, retroactive to 1 January 2009. Writes `results/amendment-notes.csv`.

**Citations of earlier versions and of repealed acts checked** (`tools/historical.py`, `tools/pdf_structure.py`, `SwissLaw.Gen.Historical`, ROADMAP 115). The 20 citations of the law as it was («KAG in der Fassung vom 1. März 2013», «KKV-FINMA in der Fassung vom 1. Januar 2015», the repealed Bankenverordnung of 17 May 1972 in ABV-FINMA) are read against the text they name. That is the version in force from that day; for a day an amendment was adopted, the version from its entry into force; for a repealed act, its last consolidated version, found in Fedlex by title and date. Fedlex has no XML for five of the six texts, so `tools/pdf_structure.py` reads the PDF/A from its word boxes. On the acts in force it agrees with the XML for all articles of BankV and FINIG, 188 of 191 in KAG, and 99 % of subdivisions. The six texts become structures in `SwissLaw/Gen/Historical/`, and the kernel proves that all 29 provisions cited are in force there. Fedlex's answers are kept in `.cache/fedlex/historical.json`, so the pipeline runs offline. Writes `results/historical.csv`.

**Editorial corrections recorded** (`tools/corrections.py`, `SwissLaw.Gen.Corrections`, ROADMAP 114). Every footnote of the acts in force that notes a correction (Berichtigung), in articles and annexes, becomes a record: 21 corrections in 11 acts. Each has the subdivision, the day of the correction and of its publication, the AS reference, the corrector (the Drafting Committee of the Federal Assembly in 9 cases, Art. 58 ParlG or earlier Art. 33 GVG), and the languages it concerns (6 only the French or Italian text). A footnote listing several corrections gives one record each. The kernel checks that every correction stands at a subdivision or annex of its act.

**A minimal published SR index** (`tools/sr_cited.py`, `docs/data/sr-index.json`, ROADMAP 113). The 101 acts the project's results refer to, each with SR number, abbreviation, short title, title and ELI. They are the acts of the project and everything its acts, ordinances and FINMA's circulars cite or rest on, treaties included. Every SR number in the results can be followed without Fedlex. The index of the whole collection stays in the untracked cache, as before.

**CI regenerates the generated files from a pinned snapshot** (`tools/snapshot.py`, `data/snapshot.json`, ROADMAP 111). The pipeline's inputs (313 cached files: Fedlex XML of every version and language, SR index, FINMA circulars, consultation drafts) pack into a reproducible 20 MB archive, with the sha256 of the archive and of every file recorded. Unpacked into an empty cache, the snapshot rebuilds every generated file without the network, identical to a run on the full cache. The CI step unpacks the published archive, reruns the pipeline and fails on any difference; it is skipped until the archive's URL is recorded. `docs/data/links.json` is committed in its now-deterministic order.

**Deterministic outputs** (`tools/check_determinism.py`, ROADMAP 110). The act names in `docs/data/links.json` were written in a set's iteration order, and so were the findings comparing the German text with the French and Italian (`tools/textchecks.py`). Both are now sorted. `tools/check_determinism.py` runs the pipeline under two Python hash seeds and compares all 245 generated files; none differ.

**Faster `allInForce`** (`SwissLaw.Kernel.Structure`, ROADMAP 109). The kernel decides `Act.allInForce` in one pass over articles and citations together when the citations follow the order of the act (`mergeInForce`), as 121 of the 123 lists in the hand-written modules do, and falls back to a search per citation otherwise or for annexes. `Act.allInForce_sound` proves either way means every citation is in force. The 106 citations of `BV.Competences` take 2.6 s instead of 8.3 s. One list (ERV transitional provisions) was put in the act's order.

**A typed path in the kernel** (`SwissLaw.Kernel.Path`, `SwissLaw.PathCheck`, ROADMAP 108). Paths stay strings in the generated structure. `Path` gives them a type: a list of segments, each a number with an optional Latin suffix or letter, a letter, a transitional item «Z14», or a decimal outline. There are a parser and renderer the kernel evaluates, parent and containment (`parent_within` proved), the citation form («Abs. 2 Bst. c Ziff. 1») and `Act.inForceAt`. The kernel proves that every subdivision of every version of every act (162 versions) parses, renders back, is unique in its article and has its parent, with exactly two exceptions, both XML defects of earlier consolidations that Fedlex has since corrected: LiqV Art. 15b 2020–2023 (Abs. 2 tagged inside Abs. 1) and FINMA-GebV Art. 3 2020–2024 (letter printed «a^ter^ter»). The check also found and fixed two generator faults: an unnumbered introductory sentence (StGB Art. 323, 324, «para_u1») and a list's closing sentence (PfG Art. 46, «[tab]») had become subdivisions. `Gen.Dated.all` lists every dated act.

**All consolidations since 2020** (`tools/fetch.py --since`, ROADMAP 107). The cache now holds every consolidated version since 2020 for which Fedlex publishes XML, starting with the one in force on 1 January 2020, not only the last three: 109 earlier versions (from 69), 32 of them sharing the next version's structure. Every tool reading earlier versions uses them. The timelines date 225 provisions exactly (from 146), and the version diffs cover 109 steps. The generated `SwissLaw/Gen/Dated/` grows from 0.8 to 2 MB and builds in seconds.

**Amendment history per subdivision** (`tools/enrich.py`, `tools/timeline.py`, ROADMAP 106). Each footnote «Eingefügt / Fassung gemäss / Aufgehoben …» is now dated at the subdivision it stands in (`path` in `docs/data/history.json` and in the `amendments` table): 2181 events, 1320 of them below the article. A provision's timeline lists only the amendments of the provision, of what contains it, or of what it contains. Its «since» bound uses that: a provision no amendment concerns is as old as its article, which tightens 98 upper bounds (BV Art. 112 Abs. 1 predates the 2008 vote on its Abs. 2–4). No bound gets later and no exact day is lost. The article's amendments still count where the footnotes do not explain a change, or where a sibling's insertion gave the provision its address («1/a» once Abs. 2 is inserted). The timeline view and the video count one event per article and amending act, as before.

**Identical paragraphs across acts** (`tools/same_text.py`, `SwissLaw.Gen.SameText`, ROADMAP 105). Paragraphs and list items of at least 60 characters are normalized (spacing, dashes, list-end punctuation) and grouped when the same wording stands in two or more acts in force: 80 wordings at 201 sites, such as the penal provisions of BankG, FINIG, FinfraG and FINMAG. The kernel checks the count, that each group spans two acts, and that no site is in two groups. 114 pairs at least 90 % alike without being equal are listed with their differences (`results/near-text.csv`).

**Delegations no ordinance exercises** (`tools/council_tasks.py`, `SwissLaw.Gen.CouncilTasks`, ROADMAP 104). The clauses of the federal acts that give the Federal Council rules to make (92 tasks, 39 powers) are matched with the Federal Council ordinances that name their article as a basis. Setting the date of entry into force and case-by-case decisions are left out. 108 clauses are named. The kernel checks the 14 tasks no ordinance of the project names: 4 in StGB (its ordinances are outside the project), and others carried out without the basis being named (KKV Art. 54 sets the SICAV minimum deposit of KAG Art. 37 Abs. 2 but has no basis line) or outside the project.

**Term pairs across German, French and Italian** (`tools/term_pairs.py`, `SwissLaw.Gen.TermPairs`, ROADMAP 103). The defined terms of «Begriffe» articles and the short forms in parentheses are paired with their French and Italian equivalents, read from the same site of the other language versions: 456 of 507 are found in all three. Renderings that differ only in an ending or quotation marks, or of which one contains the other, count as one class. The kernel checks exactly which German terms have more than one rendering class per language. Finding (wording, confirmed by a second reading): APV-FINMA's French still writes «SCPC», the name the limited partnership for collective investment had before 1 July 2016, at three sites, while its German and Italian use «KmGK» and «SAcCol» and KAG Art. 98 introduces «SCmPC».

**Defined terms** (`tools/defined_terms.py`, `SwissLaw.Gen.DefinedTerms`, ROADMAP 102). 595 terms defined in 41 acts, gathered from four kinds of definition: items of «Begriffe» articles, short forms in parentheses (act abbreviations such as «(DSG)» and citations are excluded), «Als … gilt/gelten» and «im Folgenden». Each comes with its uses in the act and in the ordinances that belong to it. 213 are used nowhere else. 27 short forms are used in an article before the one that introduces them (KAG «KmGK» from Art. 9, introduced in Art. 98). The kernel checks the counts and that list.

**Citations of EU and foreign law as a class of their own** (`tools/foreign_refs.py`, `SwissLaw.Gen.ForeignRefs`, ROADMAP 101). The 166 citations of law that is not Swiss federal law in 25 acts are classed as numbered EU instruments, EU or EEA law as a whole, treaties, the law of another state, or international standard setters. Dated treaties are resolved to their SR 0.x number by name, date and subject: 5 of 6 resolve, and «Genfer Abkommen vom 12. August 1949» names four and stays open. The kernel proves the counts, the resolutions, and that no such citation is taken for a domestic act. Annex text is now joined with spaces between paragraphs, which finds 4 more Basel citations (294).

**Citations of the Basel standards resolved** (`tools/basel_refs.py`, `data/basel-registry.json`, `SwissLaw.Gen.BaselRefs`, ROADMAP 100). A registry of the Basel Framework (14 standards, 123 chapters, 3438 paragraphs), read from the table of contents and paragraph numbers of the consolidated PDF on bis.org, with a check that each chapter's paragraphs run without a gap. The 290 citations of Basel sections in the articles and annexes of the acts in force and of the law ahead («Ziffer 30.28 LEX», «Ziffern 30.21, 30.26 und 30.30 des Basler Mindeststandards zur Kapitaldefinition (CAP)», «Ziffer 40.20 Absatz 2 …», «Ziffern 10–12, 30–33, 90 und 99 MAR») are found and checked; the kernel proves that all resolve, with a negative check.

**Citations into annexes resolved** (`tools/annex_refs.py`, `SwissLaw.Gen.AnnexRefs`, ROADMAP 99). The 181 citations of annex points in the articles and annexes of the acts in force («Anhang 3 Ziffer 3.1», «Ziffer 2 des Anhangs 1», lists such as «Anhang 2 Ziffern 5, 6, 7 und 8.1 LiqV») are found, given the act named after them (or after a later citation of the same annex in the sentence), and checked against that act's annexes; the kernel proves per act exactly which fail (`annexFaults`, with a soundness theorem). Finding: OffV-FINMA Anhang 2 (table LIQ1) cites «Anhang 2 Ziffern 1.1.1 und 2.1.12 LiqV»; LiqV Anhang 2 has no Ziff. 2.1.12. The French text reads 2.1.1, the Italian 2.1.12. The annex parser now reads points written as paragraphs («1.1 Flüssige Mittel», BankV Anhang 1) and in table rows whose number stands in a cell of its own, and marks a point repealed only on «…» or «Aufgehoben».

**`LiqV.Lcr.rate` and `inflowRate` checked against the annex tables** (`LiqV.AnnexCheck`, ROADMAP 98). Each outflow and inflow class is given its Ziffer of Anhang 2 or 3; the kernel checks, for the text of 2027 and in force, that every class has the rate of its row (or one of the percentages its row states in words, as for Ziff. 9.1 or 14.1), and that every rated row belongs to a class (Ziff. 9.2 shares `contingent` with 9.1, with the same rates). `LiqV.Nsfr`'s ASF and RSF tables are proved equal to Anhänge 4 and 5 row for row (apart from the module's split of 5.1 and 6.1 by loan-to-value, and the factors in words of 8, 9.1, 9.2). `tools/annex_tables.py` now gives a rate on a dash row to the point it continues (Anhang 2 Ziff. 3.2) and records the percentages of rates in words.

**Annex rate tables as typed data** (`tools/annex_tables.py`, `SwissLaw.Gen.AnnexTables`, ROADMAP 97). The tables of LiqV Anhang 2 (outflow rates, 79 rows), 3 (inflow rates, 19), 4 (ASF, 19) and 5 (RSF, 36), read from the Fedlex XML in force and of 2027: per row the Ziffer, the words, the rate in basis points (or none, for headings and rates stated in words) and the rate as written. The kernel checks every row against the annex points of the generated structure and that no rate changes in 2027; the words of six rows do (Anhang 2 Ziff. 1.1, 1.2, 3.1, 9.3.5; Anhang 4 Ziff. 6.6; Anhang 5 Ziff. 1.5). Also `docs/data/annex-tables.json`.

**Annexes in the generated structures** (`SwissLaw.Kernel.Structure`, `tools/generate.py`, ROADMAP 96). `Act` has a field `annexes`: each annex («Anhang 2», «Anhang» when there is only one) with its numbered points (Ziffern) from the items, levels and table cells of the XML, and their status. `allInForce` resolves `("Anhang 2", "14.1")`. The acts in force, those of the law ahead and the earlier versions carry them: 93 annexes in 28 acts. `LiqV.Lcr` and `LiqV.Nsfr` now prove the points of Anhänge 2–5 they cite in force (and in 2027), with a negative check.

**The view explains a built consolidation** (`tools/upcoming.py`, `docs/views.js`, ROADMAP 95). For a version Fedlex lists without its text, the data and the law-ahead view now say how `tools/consolidate.py` built it (the base version and the amendment instructions applied, or the provisions that lapse and the article restored), link the amending act on Fedlex, list the articles changed and give the builder's record on amendments Fedlex has since published (84 of 86 provisions). `#upcoming/2029-01-01` opens the view on that step.

**The dated steps as a calendar file** (`tools/calendar_ics.py`, `docs/data/law-ahead.ics`, ROADMAP 94). An iCalendar file (RFC 5545, reproducible) with an event for each step of the law ahead (the acts changed and brought, the circulars repealed), the open consultation, and each stage of FINMA's announced projects over the quarter given. Linked from the law-ahead view.

**BV Art. 127 of 2029 recorded** (`BV.Competences`, ROADMAP 93). The BV of 1 January 2029 (AS 2026 212) adds Art. 127 Abs. 2bis: the cantons may depart from the principles of Abs. 2 for property taxes on second homes mainly used by their owners, if neither the Confederation nor the cantons tax their rental value. Formalized (`mayDeviate`; proved false while either taxes the rental value, and under the text in force). Effect on the formalized provisions: none; the table of competences cites Art. 127 Abs. 3, unchanged, and the kernel checks both paragraphs in the text of 2029.

**The document checker names the provision that replaces a margin number** (`tools/check_document.py`, ROADMAP 92). A citation of a margin number of circular 2013/7, 2015/2 or 2019/1 («FINMA-RS 2015/2 Rz 104–110», «Rz 84 des FINMA-RS 2019/1») is reported with the articles of the RVV-FINMA or LiqV-FINMA that take it over, from the concordance of `tools/concordance.py`, or as in no row of FINMA's tables. The invented example document cites three.

**Circulars 2013/7, 2015/2 and 2019/1 mapped margin number by margin number** (`tools/concordance.py`, `data/concordance.json`, `SwissLaw.Gen.Concordance`, ROADMAP 91). FINMA's concordance tables in the explanatory reports to the RVV-FINMA and the LiqV-FINMA, transcribed with their source and hash; their ranges expanded over the margin numbers of each circular (from the table of contents where the PDF has none in its text). 8 of 17 margin numbers of 2013/7, 97 of 105 of 2019/1 and 392 of 486 of 2015/2 are taken over; the kernel checks that every article named is in the ordinance of 2027. Finding: the LiqV-FINMA report assigns Rz 294.5 and Rz 391.1 of circular 2015/2, which does not have them. Also fixed: `tools/circulars.py` took a line of text ending in «gemäss Rz» before its margin number for a line of the table of contents and dropped the margin number (Rz 198 of 2015/2); the citations found are unchanged.

**The lag between the AS and the Fedlex consolidation, tracked** (`tools/as_lag.py`, `data/as-lag.json`, ROADMAP 90). From Fedlex's record of the consolidated version each amendment went into (`jolux:impactConsolidatedBy`) and the publication days of both: 147 amendments since publication days are recorded; median lag 5 days, 101 within a week, at most 321; 19 consolidated only after entry into force. Pending: the ERV of 2029-01-01 (AS 2026/207), built from the AS by `tools/consolidate.py`. Results in `results/as-lag.csv` and `docs/data/as-lag.json`.

**Unchanged structures shared between versions** (`tools/dated.py`, ROADMAP 89). An earlier version whose articles and subdivisions are those of the next version is no longer written out again: its module takes the next version's structure with its own date and proves by `rfl` that they agree. 25 of the 69 earlier versions share; `SwissLaw/Gen/Dated/` shrinks from 1.2 MB to 0.8 MB. The steps of the law ahead already generate only the acts they change.

**A changed quotation fails the check until its module is updated** (`tools/check_steps.py`, ROADMAP 88). A module that quotes a wording which a later step of the law ahead changes must also formalize that step for the act; the audit (and so CI) fails until it does. The check found one module, `LiqV.Nsfr`, quoting Art. 17p Abs. 2 in today's wording; it now formalizes the 2027 text of Art. 17l Abs. 1 (SNB liquidity support that FINMA declares eligible counts as funding of a year or more) and Art. 17p (assets and liabilities; the four conditions unchanged). With it every formalized provision reworded in 2027 is formalized in both versions. The self-test covers the new rule.

**Worked examples under the law of each step** (`SwissLaw.StepExamples`, `tools/step_params.py`, ROADMAP 87). Fourteen worked examples of the rules formalized in more than one version (ERV Art. 72a, 100, Anhang 3 and 9; GwV-FINMA Art. 10, 37, 56, 65; FinfraV Art. 62; LiqV Art. 15a; BankV Art. 42b; FINMA-GebV Art. 3; FinfraG Art. 41–41c) run on the law in force, of 2027 and of 2029; the kernel proves each result and the list of differences (twelve from 2027, one from 2029, one unchanged). The 22 figures of the parameter register are checked against the text of every step: all hold.

**The FINMA-GebV changes of 2027 in `FINMAG.Levy`** (ROADMAP 86). Art. 3 Abs. 1 FINMA-GebV names, for each supervisory area, the letter of Art. 15 Abs. 2 FINMAG whose criteria measure its levy. In force, the big banks and the other banks and securities firms point to Bst. a, which the FINMAG in force has repealed (two findings); from 2027 they point to Bst. abis. Proved: in force exactly those two areas point to a repealed letter, in 2027 none does. The law-ahead report now also lists citations that fail today and go because the amendment rewrites or removes them (`crossGone` in `docs/data/upcoming*.json`, shown in the view): these two. README: the formalized provisions changed in 2027 brought up to date (17 reworded, 15 formalized in both versions, one repealed).

**The FinfraV changes of 2027** (`FinfraG.RepositoryAccess`, ROADMAP 85). The FinfraV of 2027 changes one provision: the Electricity Commission's access to trade repository data (Art. 62 Abs. 1 Bst. f) extends from derivatives on power to those on gas. Art. 62–63 are formalized as one decision, `grants`, in both versions; proved that 2027 only widens access, that the Electricity Commission's gas derivatives are the only difference, that requests aimed at central banks are refused whoever asks, and that FINMA and the SNB see everything else.

**The GwV-FINMA of 2027 beyond Art. 56** (`GwG.FinmaChanges2027`, ROADMAP 84). Formalized with both versions where a rule changes: Art. 65 Abs. 2 (a supervised intermediary keeping sub-accounts for individual clients must now always declare the beneficial owner; proved that every case requiring a declaration before still does), Art. 10 Abs. 2–3 (the relief for domestic payments for goods and services is repealed; proved the 2027 relief never allows what today's forbids), Art. 37 Abs. 3 and 5 (correspondent banking), Art. 30 (embargo measures; every provision it applies is proved in force in 2027), Art. 9b, and the new editions of the incorporated self-regulation (VSB 27, SVV regulation of 2026) named consistently by Art. 35, 40 and 41.

README: the formalized provisions reworded in 2027 brought up to date (ten, eight formalized in both versions).

**The ERV changes of 2027 mapped to the formalized rules** (`ERV.Changes2027`, ROADMAP 83). Each provision AS 2026 207 changes from 1 January 2027 is listed with the Lean rule it moves. Proved: the 2027 loan-to-value ratio (undrawn parts of commitments only) never exceeds the wording in force read literally; the exemptions from the annual report of the twenty largest positions grow (supranational organisations, counterparties FINMA designates); a foreign covered bond that fails Art. 71b Abs. 1 takes its issuer's weight; for defaulted positions (Anhang 3 Ziff. 5.2–5.3) the part weighted at 100 % or 150 % grows to include the mortgage-covered part. Art. 100 Abs. 5bis–5quater were already formalized ahead; Art. 5b Abs. 4, 109 Abs. 6 and 115 Abs. 3 move no parameter.

**Act structures indexed by date** (`tools/dated.py`, ROADMAP 82). Each act is one Lean value, `SwissLaw.Gen.Dated.<Act>`: its 122 versions the project has (69 earlier versions from the cache, generated as structures in `SwissLaw/Gen/Dated/`; the versions in force; those of the law ahead), each with the day it applies from, and `on d` for the version of a day. The kernel now checks the nine citations in FINMA circulars recorded as last resolving in a given version: each resolves there and not in the version in force.

**«Valid on»: the version of every act that applies on a day** (`tools/valid_on.py`, ROADMAP 81). `data/versions.json` records the dates of applicability of every consolidated version Fedlex lists for the 43 acts (445 versions); `--on DATE` prints, per act, the version Fedlex applies and the one the project models. `SwissLaw/Gen/ValidOn.lean` gives `versionOn` and `modelledOn` and proves that every modelled version is listed by Fedlex, that none was older than Fedlex's on the day it was asked, and that the two agree on each step's date.

**Each module names the step it quotes** (`tools/check_steps.py`, ROADMAP 80). A hand-written module proves its provisions in force against a step (`Gen.ERV.act…` for the law in force, `Gen.Upcoming.ERV.act…` for 2027, `Gen.Upcoming2029…`); every quotation it makes of that act must now be in the text of a step it names. 1045 quotations in 87 modules pass; the check runs in `tools/audit.sh`, with a self-test that turns the 2027 theorems of `BankG.DepositProtection` into theorems of the law in force and expects a report.

**A timeline per formalized provision** (`tools/timeline.py`, ROADMAP 79). For each of the 1296 provisions the Lean modules formalize: the amendments of its article from the footnotes, its status and wording in every cached version and in the law ahead, and the drafts that would change it (`docs/data/timeline.json`, `results/timeline.csv`, and a view in the timeline tab). The day the wording in force applies from is exact for 143 provisions and an upper bound for the others; 11 change in the law ahead, 45 in the consultation draft. `SwissLaw/Gen/Timeline.lean` proves each timeline in order, its start no later than the version in force and its next change after it.

**Side-by-side text in the view of the law ahead** (ROADMAP 78). For each date of the law ahead, `docs/data/upcoming*.json` now carries `provisions`: every changed article of an act in force with its text before and after (up to 4,000 characters each), its kind and the modules that formalize it; the view shows them as cards with the changed words marked, filtered by act or to formalized articles (35 articles in 2027, 7 in 2029). The diff card is shared with the version-history view (`diffCard` in `docs/views.js`), and the comparison of two versions is one function, `compare.article_changes`, used by both; `docs/data/diffs.json` is unchanged by the move.

**FINMA's announced projects as dated steps** (`tools/finma_projects.py`, ROADMAP 77). FINMA's overview of its regulatory projects (status 1 September 2026) is recorded in `data/finma-projects.json`: eight projects, their instrument, circulars, ordinance and the quarters of consultation, adoption and planned entry. Each planned entry quarter is a dated step, kept apart from the steps of the law ahead. `SwissLaw/Gen/FinmaProjects.lean` proves that the stages come in order, that the LiqV-FINMA and RVV-FINMA projects are planned for the day `tools/upcoming.json` repeals RS 2015/2, 2019/1 and 2013/7, and that one plan comes before its basis: the HBEV-FINMA revision, planned for Q1/2028, is to carry out ERV Art. 32 Abs. 2bis, which enters into force on 1 January 2029.

**Consultation drafts as a «proposed» step, apart from adopted law** (ROADMAP 76). `tools/proposed.py` reads the drafts listed in `data/proposed.json` from their official PDFs (text kept in `sources/proposed/` with a manifest) and records each proposed change: amended, inserted, repealed or renumbered article, structure heading, transitional provision, annex; the paths a heading names («Abs. 3 Bst. a, c Ziff. 1 und d» → 3/a, 3/c/1, 3/d). The first step is the consultation of 12 August 2026 on the BankG (and eight acts in its annex) and the LiqV: 180 changes. `SwissLaw/Gen/Proposed.lean` proves that no step is adopted, that what a draft inserts is absent from the act in force and what it amends, repeals or renumbers is present, and lists the 45 formalized provisions it would change, each in force now. Nothing of a draft enters the generated acts or the checks. Also: `results/SCHEMA.md` is generated by `tools/results.py`, so the rows for `built-changes.json` and `builder-tests.json` are now kept there; the language findings are sorted by id, so `Gen/Findings.lean` no longer changes order between runs.

**Fix: `allInForce` lists read one at a time.** `tools/upcoming.py`, `tools/compare.py` and `tools/norms.py` found the provisions a module formalizes with a pattern that could run past a list ending in `= false` to the next `= true`, and so take the provisions of one list for those of another. The pattern now stops at the list's closing bracket. The 2029 report counts again the five provisions of FinfraG Art. 41a–41c that `FinfraG.ForeignVenues` formalizes and the 2029 text no longer has.

**2029 with an extension of FinfraG Art. 41a–41c** (`FinfraG.ForeignVenues`, ROADMAP 75). The amendment of 2023 lapses after five years unless the Federal Council extends it, each time by at most five years and only while the list of Art. 41c Abs. 2 names a jurisdiction. The alternative world is a list of such extensions; proved that without one it is the world Fedlex lists, that one of five years keeps Art. 41a until the end of 2033, and that an extension without a listed jurisdiction or of more than five years has no effect.

**The builder tested against published versions** (ROADMAP 74). `tools/builder_test.py` rebuilds amendments whose result Fedlex has published and compares provision by provision; the differences are recorded in `results/builder-tests.json` and a change of them fails the run. The first cases, the ERV, LiqV and BankV of 2027 from AS 2026 207, found six gaps in the builder, now closed: sentence amendments («dritter Satz», «3e phrase», «terzo periodo»), introductory sentences («Einleitungssatz»), whole articles given under a reference with their heading («Art. 42b Privilegierter Betrag»), a paragraph added to an article with one unnumbered paragraph, the order of «Bst. dbis», and an abbreviation test that split sentences at «werden.». 249 of 253 provisions now agree; the other four are an editorial «sowie» the consolidation dropped. The 2029 builds are unchanged.

**French and Italian builds checked** (ROADMAP 73). `tools/consolidate.py` already built the versions of 2029 in all three languages; it now compares what each build changes against its base and fails unless the French and Italian builds change the same provisions as the German one. They do: 6 provisions of the ERV, 20 of the FinfraG (`results/built-changes.json`). Their structure is compared with the German by `tools/upcoming.py` as before (no difference).

**Consolidation builder: repeals, new articles, renumbering** (ROADMAP 72). `tools/consolidate.py` turns a quoted «Aufgehoben» (Abrogé, Abrogato) into the «…» a consolidation prints, inserts a quoted article in printed order or replaces the article of that number, and renames articles and paragraphs listed under `renumber` before the amendments apply. The Fedlex amendments built so far use none of these, so the markup assumed for them is that of the structured amendments (AS 2026 207) and is checked by `--selftest` on an invented act (in CI); the existing built versions come out byte for byte the same.

**Fedlex watch** (ROADMAP 71). `tools/watch_fedlex.py` asks Fedlex for the consolidated versions of every act and of the acts of the steps ahead, and reports versions in force newer than the ones used and versions ahead that no step names; a weekly workflow opens or updates an issue with the report.

**Money laundering** (`SwissLaw.Penal.MoneyLaundering`, ROADMAP 70). The StGB is among the acts (41 in all); the penal table's categories are now proved against StGB Art. 10 and 103. The generator stops a top-level Ziffer list at a number the article does not have, reads «−» as a range, and takes subdivisions missing from the Fedlex markup from `data/markup-supplements.json`; the language check reads French and Italian bounds placed after the amount. New generated findings: StGB Art. 66 Abs. 2, 172ter Abs. 2 and 333 Abs. 3 cite repealed provisions; the Italian Art. 349g still cites the data protection act of 1992.

**Bank insolvency** (`SwissLaw.BankG.Insolvency`, ROADMAP 69). The roadmap named BIV-FINMA; it was replaced in 2025 by InsV-FINMA, which this module formalizes. Proved that the Art. 39 waterfall conserves the proceeds and that creditors receive anything only once every estate obligation is paid in full.

**Custody of intermediated securities** (`SwissLaw.BEG.Custody`, ROADMAP 68). Proved that no client receives more than its holding and that the custodian's own holdings, where they cover the gap, make every client whole.

**Pfandbriefe** (`SwissLaw.PfG.Pfandbrief`, ROADMAP 67). PfG, PfV and the BEG are now among the acts (40 in all). The generator reads «des Schweizerischen Zivilgesetzbuches» as a citation of another act and keeps decimal outlines («1.1.2», PfV Art. 20) apart from paragraph numbers. New generated finding: PfG Art. 3 defines the cantonal bank by BankG Art. 3 Abs. 4, which is repealed (the definition is in Art. 3a).

**Distinct unit types** (`SwissLaw.Units`, ROADMAP 66). `Francs`, `Bps` and `Count` keep a rate from being added to an amount where figures come in; the core stays on `Nat` so that `decide` and `omega` still prove the rules, and the typed operations are proved to be the `Nat` ones.

**One bank record** (`SwissLaw.Bank`, ROADMAP 65). The module records are projections of one `Bank`, so Tier 1, balance sheet and category agree by construction; proved that a bank reaching three category-3 thresholds never qualifies for the small-bank regime.

**Delegation bounds** (`SwissLaw.DelegationBounds`, ROADMAP 64, open item 62). Three ordinance figures proved within their acts; finding FINIV-31-2-half: liability insurance under FINIV Art. 31 Abs. 2 lets own funds fall to half the statutory quarter of fixed costs.

**Ordinance figures as parameters** (`SwissLaw.Params`, ROADMAP 63, open item 60). A change of any registered figure now breaks the register entry, its tie theorem and the quote check together.

**FINMA fee schedule** (`SwissLaw.FINMAG.FeeSchedule`, ROADMAP 62). The Anhang is generated from the source text; proved every range proper, the item numbers distinct, and that 50 million of balance sheet puts a central counterparty in the upper band but an exchange in the middle one.

**Foreign trading venues before and after 2029** (`SwissLaw.FinfraG.ForeignVenues`, ROADMAP 60). The share-trading recognition of Art. 41a–41c is absent from the text in force from 1 January 2029; `lapse_effect` shows a venue needing it on 31 December 2028 and not a day later.

**FinfraV-FINMA numbers** (`SwissLaw.FinfraG.FinmaNumbers`, ROADMAP 59). Proved that trading book and lending alone can never exceed the 10 % overall cap, so it binds only through settlement positions.

**Trading venues and OTFs** (`SwissLaw.FinfraG.Venues`, ROADMAP 58). Proved that every facility that is not a venue falls under one letter of Art. 42, that discretionary rules always make an OTF, and which duties are venue-only and which OTF-only.

**Small financial counterparties over time** (`SwissLaw.FinfraG.RollingThreshold`, ROADMAP 57). New finding FinfraG-99-2-dip: one day with the average below the threshold restarts the four months, so status can be kept indefinitely.

**Mandatory-offer minimum price** (`SwissLaw.FinfraG.MinimumPrice`, ROADMAP 56). Proved that the rounded-up average covers the turnover, that trading older than 60 days does not move it, and the twelve-month edge for prior purchases.

**L-QIF** (`SwissLaw.KAG.LQIF`, ROADMAP 55). Proved that the L-QIF limits of KKV Art. 126p are exactly those of other funds for alternative investments, and that the start-up periods for minimum assets and for the investment limits both end two years after launch at the latest (absent the limits extension).

**KKV-FINMA numbers** (`SwissLaw.KAG.FundRisk`, ROADMAP 54), the first module on the KKV-FINMA. Proved that opposite futures add up in the gross derivative exposure, that more than six outliers in 250 backtests trigger notice and older ones drop out, and that net assets plus 100 % of derivatives never exceed the 200 % ceiling.

**Real-estate and other funds** (`SwissLaw.KAG.RealEstateFunds`, ROADMAP 53). Reading adopted: a building with at most 20 % commercial income is residential; Art. 86 Abs. 2 gives no figure for it.

**Fund types and investor access** (`SwissLaw.KAG.FundTypes`, ROADMAP 52). New finding KKV-129a-KAG-123: the ordinance relieves offers to opted-out investors under long-term advice of the representative condition, while Art. 123 Abs. 1 KAG still requires a representative for them.

**Securities firms** (`SwissLaw.FINIG.SecuritiesFirms`, ROADMAP 51). New finding FINIV-70a-5-forty: the French text caps subordinated bonds at 40 % of the excess over 1.5 million, while the German and Italian also read as a 40 % weight on the bonds.

**Portfolio managers and trustees** (`SwissLaw.FINIG.PortfolioManagers`, ROADMAP 50), the first module on the FINIV and FINIV-FINMA. Proved that insurance never replaces more than half the own funds (`half_needed`), that a firm can be small for one test and large for the other (`both_at_once`), and the middle band in which neither applies.

**Prospectus review periods** (`SwissLaw.FIDLEG.ReviewPeriods`, ROADMAP 49). Reading adopted: «Kalendertage» are counted plainly; the VwVG reading is computed alongside and proved to differ around Christmas (27 December against 12 January).

**Ombuds offices** (`SwissLaw.FIDLEG.Ombuds`, ROADMAP 48). New finding FIDLEG-77-optin: the duty to join follows the statutory class of Art. 4, so a provider serving only clients who opted in to retail treatment need not join, and one serving only opted-out clients must.

**Suitability at portfolio level** (`SwissLaw.FIDLEG.Suitability`, ROADMAP 47). Reading adopted: the acts set no measure of portfolio risk; the module uses a weighted average risk class and a cap on the high-risk share, replaceable without touching the outcome logic. Proved `execution_notice`, `explanation_compensates`, `professional_presumed`, `outside_strategy_against`.

**FIDLEV** (`SwissLaw.FIDLEG.Fidlev`, ROADMAP 46), the first module on the ordinance. Proved that one retail holder makes a joint asset retail, that one holder who does not declare blocks a joint opting-out, and that consent inside the general terms never lets the KID follow the trade.

**GwV-FINMA thresholds** (`SwissLaw.GwG.Thresholds`, ROADMAP 45). The 29 amounts were found by searching the source for «Franken»; the 2027 text states the same ones.

**PEPs and higher-risk criteria** (`SwissLaw.GwG.RiskCriteria`, ROADMAP 42 and 43). Items 41 (the triggers of Art. 6 GwG) and 44 (termination under Art. 9b GwG, counted in Arbeitstage) were already covered by `GwG.mustClarify` and `GwG.mayTerminate`; ROADMAP now says so.

**Rating-downgrade triggers** (`SwissLaw.LiqV.RatingTriggers`, ROADMAP 40). Reading adopted: a trigger the current rating already reaches is no longer contingent.

**Operative deposits and derivative netting** (`SwissLaw.LiqV.OperativeDerivatives`, ROADMAP 38 and 39). New logic finding `LiqV-FINMA-56-2-3`: Art. 56 Abs. 2 makes another Swiss bank's deposits operative by agreement, Abs. 3 sentence 2 makes its demand deposits non-operative for every bank; Abs. 6 Bst. c excepts the agreements for small banks, Abs. 3 does not. Second reading in data/verify/.

**Special retail funding** (`SwissLaw.LiqV.RetailClassifiers`, ROADMAP 37): five LiqV-FINMA rules that move a funding item into another outflow class or change its reported maturity.

**Insurance cap across clients** (`SwissLaw.LiqV.RetailAllocation`, ROADMAP 36). Computes what `Lcr.retailLines` took as the input `withinCap`. Reading adopted: within each bucket, clients in the order given (the text sets none).

**HQLA categories** (`SwissLaw.LiqV.Hqla`, ROADMAP 35). `level` decides the category of an asset; `value` applies the haircuts of Art. 15b Abs. 4 and 6. The 2027 text (Art. 15a Abs. 1 Bst. dbis, Abs. 2bis) is modelled ahead of 1 January 2027 behind `v2027`; proved `widening_2027`. The FINMA's designation of 2b assets and the requirements of Art. 15d are inputs.

**The LCR in foreign currencies** (`SwissLaw.LiqV.ForeignCurrency`, ROADMAP 34). New logic finding `LiqV-FINMA-32-4-negative` on the LiqV-FINMA in force from 1 January 2027: Art. 32 Abs. 4 excludes a currency's assets from the LCR in francs when its LCR is «negativ». Without the inflow cap (LiqV Art. 17a Abs. 2) that happens only when inflows exceed outflows, so the rule never catches a currency short of liquidity. Second reading in data/verify/. `tools/explore.py` now finds the source of a finding on an act not yet in force in `sources/upcoming/`.

**The 90-day horizon** (`SwissLaw.LiqV.Horizon90`, ROADMAP 32 and 33). Art. 23–24 and Anhänge 6–8 are unchanged in 2027, and the Anhang 2 categories named in Art. 23 Abs. 2 keep their numbers and subjects in the new Anhang 2. Readings adopted: no cap on inflows within the horizon (Art. 23 sets none); which assets are «anrechenbar», and whether assets held against the LCR count again, stays an input.

**NSFR calculator** (`SwissLaw.LiqV.Nsfr`, ROADMAP 31). Computes the ASF and RSF that `LiqV.Ratios` takes as inputs. New logic finding `LiqV-Anhang4-equity-6-12`: an equity instrument outside ASF 1.1 with six to twelve months left fits no ASF category (no effect on the ratio, as an unweighted item adds nothing); second reading in data/verify/. Art. 17l Abs. 1 and 17p change on 1 January 2027 (SNB liquidity support; interdependent «weitere Aktiva und Passiva»); the modelled rules are unaffected, and `upcoming.formalizedChanged` now counts them.

**Disclosure tables** (`SwissLaw.OffV.Disclosure`, ROADMAP 30), the first module on the OffV-FINMA. The table of Anhang 1 is generated from the source text row by row. Proved that every mandatory table has a frequency in every column it must, and that no model-approach table is asked of banks under partial disclosure. New logic finding `OffV-FINMA-7-4-CCA`: Art. 7 Abs. 4 asks banks of categories 1 and 2 for table CCA at least half-yearly, Anhang 1 asks non-systemic banks of categories 1–3 for it once a year; second reading in data/verify/.

**Trading book or banking book** (`SwissLaw.ERV.BookBoundary`, ROADMAP 29), the first module on the HBEV-FINMA. `classify`, `reclassificationAllowed`, `surcharge`; proved `banking_list_stays`, `barrier_banking`, `no_deviation_h_i`, `purpose_trading`, `no_relief`, `market_event_forbidden`.

**Simplified market-risk approach** (`SwissLaw.ERV.MarketRiskSimple`, ROADMAP 28), the first module on the MarV-FINMA. General interest-rate risk and the commodity maturity ladder use annex formulas that are images in the source; their results are inputs. New logic finding `ERV-Anhang5-6-24`: the rows of Anhang 5 («< 6 Monate», «> 6 Monate und < 24 Monate», «> 24 Monate») leave exactly 6 and 24 months uncovered, in all three languages and in the 2027 version; second reading in data/verify/.

**Financial collateral** (`SwissLaw.ERV.Collateral`, ROADMAP 27). KreV-FINMA Art. 85–101 with the haircut table of Anhang 3 Ziff. 4. Two readings adopted: the merged cells of the published table (three values over five maturity bands), and the formula of Ziff. 2, an image in the source, read as the Basel formula its legend describes. Proved `floor_twenty`, `mismatch_twenty`, `haircut_mono`, `haircut_quality`, `adjusted_ge_uncovered`.

**SA-CCR** (`SwissLaw.ERV.SaCcr`, ROADMAP 26), the first module on the KreV-FINMA. What the text states is computed; the formulas of Anhang 1 Ziff. 2–14 and 16–19 are images in the source and enter as inputs (replacement cost, multiplier, maturity factors, deltas of options; partial netting is replaced by the alternative Art. 22 Abs. 2 allows). Proved `walkaway_no_netting`, `eadSpecial_le`, `ead_mono`, `credit_factor_order`, `mpor_ge_five`, `netted_le_gross`.

**Groups of connected counterparties** (`SwissLaw.ERV.ConnectedGroups`, ROADMAP 25). `labels`, `groups`; proved `linked_same_group`, `same_group_connected`, `connected_iff` and `in_group_iff` against an inductive `Connected` (reflexive, symmetric, transitive closure of the links).

**Nth-to-default baskets** (`SwissLaw.ERV.NthToDefault`, ROADMAP 24). RVV-FINMA Art. 14 (from 2027), with a kernel-evaluable sort by risk-weighted amount. Proved `first_to_default_all`, `counted_length`, `default_adds_back`, `bought_not_reduced`.

**Trading-book positions** (`SwissLaw.ERV.TradingBookPositions`, ROADMAP 23). RVV-FINMA Art. 7–10 (from 2027): `positions` per holding and approach, `towards` per counterparty, Art. 9 as `effectiveApproach`. Proved `approach_matters_only_for_securities`, `cln_twice`, `soldProtection_le`, `mapped_sovereign_left_out`.

**Large-exposure check of a book** (`SwissLaw.ERV.LargeExposureCheck`, ROADMAP 22). Joins `ERV.LargeExposurePositions` (the parts of a total position under the RVV-FINMA) to `ERV.Concentration` (the limits of the ERV): `check`, `violations`, `largeExposures`. Proved `check_length`, `checkOne_violation_large` and `violation_in_large`.

**Software in the capital ratios** (`SwissLaw.ERV.SoftwareCapital`, ROADMAP 21). Connects `ERV.Software` to `ERV.Capital` over a list of software assets. Proved `deducted_split` (full deduction = 2029 deduction + amount weighted) and `minimum_kept`: since the CET1 regained equals the positions added at 100 %, every requirement of Art. 42 and 42c that was met stays met.

**ERV transitional provisions** (`SwissLaw.ERV.Transitional`, ROADMAP 20). Art. 148f–148i as functions of the date, beside the floor phase-in (Art. 148e, `ERV.OutputFloor`) and Art. 148d (`ERV.Systemic`). Proved `equityWeight_mono`, `equityWeight_le_final` and `all_ended`.

**Surcharges of systemically important banks** (`SwissLaw.ERV.SystemicTable`, ROADMAP 19). The bucket tables of Anhang 9 encoded for `ERV.Systemic`, in force and from 1 January 2027. Proved `size2027_le_2025` (the moved buckets never raise the size surcharge, for any Gesamtengagement) and a new logic finding, `ERV-Anhang9-1341`: under the table in force, exactly 1341 billion is under the heading of Ziff. 2.1 but in none of its buckets, the same in all three languages; the 2027 version closes it (`no_gap_2027`). Second reading in data/verify/.

**Countercyclical buffers** (`SwissLaw.ERV.Countercyclical`, ROADMAP 18). The sectoral Swiss buffer of Anhang 7 as an amount (and as basis points of all positions for `Capital.thresholds`), the scope of the extended buffer (Art. 44a Abs. 1) and its rate weighted by private-sector requirements per state (Abs. 2–3). Proved `extendedRate_le_cap` and `extendedRate_le_max`.

**Leverage exposure** (`SwissLaw.ERV.LeverageExposure`, ROADMAP 17). ERV Art. 42a with LROV-FINMA Art. 3–22, the first module on the LROV-FINMA: balance-sheet positions (Art. 5–6), derivatives (Art. 9–12), written credit derivatives (Art. 15–16), SFTs (Art. 17–19) and off-balance-sheet positions (Art. 22), and the 3 % test of Art. 42 Abs. 1 Bst. a. Proved `netted_le_gross`.

**Lessons from other legal systems.** HazardAnalysis.md section 8 draws on
the projects in legal-formalization-resources (Catala, L4, OpenFisca,
LegalRuleML, LegalLean and others): seven hazards they met, the approaches
worth adopting, and what they teach about the lawyer in the loop. ROADMAP
section O (316–325).

**Operational risk** (`SwissLaw.ERV.OperationalRisk`, ROADMAP 16). ERV Art. 90–94: business indicator component (Art. 92c) with `bic_mono`, the multiplier rules of Art. 92d (`small_bank_one`, `shortfall_one`), the loss component of Art. 93a Abs. 1 and the minimum capital of Art. 91. The formulas of Anhang 5a are images and missing from the source text, so the business indicator is an input. The README now says where this project fits among the Lean projects on Swiss law: its depth is FINMA's field, ordinances and circulars.

**Output floor** (`SwissLaw.ERV.OutputFloor`, ROADMAP 15). ERV Art. 45a Abs. 3 with the phase-in of Art. 148e, also applied to the IRB mortgage floor of Art. 77 Abs. 2. Proved: the floor rises monotonically with the date; the result is never below the modelled amount; from 2028 it is at least 72.5 % of the standardised amount.

**Comparison with lean-ch-law.** A second Lean project on Swiss law audits all
federal acts for defects. Following its findings, checked against our sources:
`tools/textchecks.py` now compares the bound of an amount across languages and
reports KKV Art. 122b, where the Italian «ma almeno 20 milioni» says at least
and the German «höchstens jedoch 20 Millionen Franken» at most; two benchmark
cases added (18); the README's «GwV Art. 1a Abs. 2» corrected to Art. 1
Bst. ater Ziff. 2. ROADMAP section N lists the further ideas (309–315).
HazardAnalysis.md section 7 draws the hazards, the lessons, the test cases
(benchmark now 20) and the new approaches from this comparison.

**Threshold deductions** (`SwissLaw.ERV.ThresholdDeductions`, ROADMAP 14). ERV Art. 35–40 as a calculator: threshold 1 for holdings of at most 10 % (deducted pro rata, Art. 37 Abs. 2), threshold 2 for significant holdings, MSR and DTA separately, threshold 3 as the fixed point of Art. 35 Abs. 4, and the 250 % weight of the remainder. Proved: the threshold-3 deduction leaves at most 15 % of the final CET1, and is the smallest that does.

**Mortgage risk weights** (`SwissLaw.ERV.Mortgages`, ROADMAP 13). The ERV of 2027: the loan-to-value ratio of Art. 72a (rounded up), the bands of Anhang 3 Ziff. 3.1–3.4, the weights of Art. 72c Abs. 5 when the conditions are not met, the factor 1.25 for subordinated claims capped by Abs. 5, and construction loans (Art. 72e). Proved: every table rises with the ratio; a subordinated claim never weighs less.

**SA-BIZ risk weights** (`SwissLaw.ERV.RiskWeights`, ROADMAP 12). ERV Anhang 2 cell by cell (the same in 2025 and 2027; checked against the source rows), with the rules choosing a cell: two lowest of several ratings (Art. 64 Abs. 6), short-term ratings and their floors (Art. 64a), the 30 % for well-capitalised class-A banks (Art. 69 Abs. 1), the SME tests of Art. 70. Proved: every rated row rises with worse ratings.

**Supervisory category** (`SwissLaw.BankG.Category`, ROADMAP 11). Art. 2 Abs. 3 BankV and Anhang 3: the highest category in which a bank reaches three of four thresholds, returned as `ERV.Category`; proved that a bank growing on every criterion never moves down. Reading adopted: «erreicht» in Art. 2 against «>» in the annex; the annex is followed.

**Insolvency measures** (`SwissLaw.BankG.Resolution`, ROADMAP 10). Art. 25–33 BankG as a procedure: what the FINMA may order on which trigger (proved: protective measures always, restructuring and bankruptcy never together), the approval of a restructuring plan (Art. 30c, 31, with the exception for systemically important banks), the creditors' rejection by more than half of the third-class claims and when a plan takes effect (Art. 31a, 31d; proved: no veto for systemic banks), and the bail-in order of Art. 30b (proved: nothing beyond the need, no tranche beyond its amount, a later rank untouched while an earlier one suffices).

**Licence conditions** (`SwissLaw.BankG.LicenceConditions`, ROADMAP 8–9). Art. 3 Abs. 2 BankG with Art. 10–17 BankV as a checklist that names the conditions an application fails; the CHF 10 million of Art. 15 BankV and the CET1 route of Art. 16. The qualified participation (10 %) and the notification duty of Art. 3 Abs. 5 when a holding crosses 10, 20, 33 or 50 % in either direction (proved symmetric).

**Fundamental rights** (`SwissLaw.BV.FundamentalRights`, ROADMAP 1–2). The
rights of Art. 7–34 BV as a catalogue with their bearers and whether a legal
person can invoke them (a reading, marked as such); a theorem ties the
catalogue to the chapter, so a new article breaks it until classified. Art. 36
as a check that names the paragraphs a described restriction fails, with
theorems: the core content is absolute, a serious restriction needs a law in
the formal sense, and a danger replaces the legal basis but not the
justification. Example: an activity ban under Art. 33 FINMAG.

**The Federal Council** (`SwissLaw.BV.FederalCouncil`, ROADMAP 5). Art. 175
Abs. 1 (seven members) as a condition of validity; Abs. 4 (regions and
language regions) as a report, with a theorem that the two are independent.
Art. 176 Abs. 2–3: the presidency year by year, and a proof that the
customary rotation meets the rules for every year.

**The debt brake** (`SwissLaw.BV.DebtBrake`, ROADMAP 4). Art. 126: the ceiling
from receipts and a cyclical factor (proved: a deficit is allowed in a
downturn, a surplus required in a boom), the raise of Abs. 3 under Art. 159
Abs. 3 Bst. c, and the compensation of overruns.

**Transitional deadlines** (`SwissLaw.BV.Transitional`, ROADMAP 6). The 13 dated
transitional provisions of Art. 196–197 as deadlines, fixed or running from a
vote (the vote dates are inputs); on the BV's version date all but the two
taxing powers (to the end of 2035) have run out.

**Federal competences** (`SwissLaw.BV.Competences`, ROADMAP 3). Every article
of Art. 54–135 BV with the kind of competence its wording confers (exclusive,
legislation, rules, framework, support, …) and the deciding words, quoted and
checked; a theorem ties the table to the chapter. Whether the cantons may still
legislate once federal law exists is a function of the kind (a reading).

**Referendum in closed form** (ROADMAP 7, item 69 of the 100-item plan).
`referendum_mandatory_iff`, `referendum_optional_iff`, `referendum_none_iff`.

Fixed: `docs/data/api.json` had not been regenerated for the new BV modules,
which failed CI on 464e378.

**Design changes from the hazard analysis** (`HazardAnalysis.md`, section 6).
- `tools/textchecks.py`: over every provision in German, French and Italian,
  doubled words and impossible dates, and the cited articles, percentages and
  sums in francs compared across languages. 11 new mechanical findings: four
  doubled words and seven citation divergences, four of them not known before
  (ERV Art. 73 Bst. b, KAG Art. 118, FINIV Art. 34 Abs. 1 Bst. d in French;
  FinfraV-FINMA Art. 30 in Italian). One-sided differences are flags in
  `results/language-checks.csv`.
- `data/benchmark/` and `tools/check_benchmark.py` (CI): 16 cases; the
  record before met 5.
- `tools/recite.py`: an independent reading of internal citations. It found
  that GwV-FINMA Art. 5 Abs. 1 Bst. a cites the GwV-FINMA's own Art. 7 and 8,
  not the GwG's; the generator is corrected. Golden: internal citations
  1840 → 1842, external 1931 → 1929.
- Scrutiny per provision in `results/counts.json`: formalized, read for a
  finding, mechanical only.
- `tools/readings.py`: the register of the 58 readings adopted
  (`docs/data/readings.json`, CI checks it is current).
- The document checker's self-test holds it to abstain on compound words
  («KAG-Investmentgesellschaften», «GwG-konforme»).
- ROADMAP section M maps the eight actions to items; 301–308 added.

**The law on 1 January 2029.** `tools/upcoming.json` now lists cumulative
steps; the 2029 step (BV, ERV, FinfraG) is checked against the law of 2027 and
has its own structures (`SwissLaw/Gen/Upcoming2029/`), kernel checks
(`SwissLaw/Gen/Upcoming2029.lean`), data (`docs/data/upcoming-2029.json`) and
place in the views («The law ahead», with a date switch). The results of 2027
are unchanged.

**Built consolidations** (`tools/consolidate.py`). Fedlex lists the ERV and
FinfraG of 2029 without text. The ERV is built from the ERV of 2027 and the
paragraphs AS 2026 207 puts into force in 2029; the FinfraG from today's,
without the provisions of AS 2023 731, which is in force until
31 December 2028, and with Art. 41 from the version before 2024. Marked as
built in the XML, the data, the manifest and the generated modules;
`tools/fetch.py --upcoming` reports when Fedlex publishes the real text.

**Formalized for 2027:** `SwissLaw.LiqV.Outflows`, the LCR as a calculator:
the outflow and inflow classes of Anhänge 2 and 3 LiqV with their rates, Art. 16
Abs. 4 and 6, and the classification rules of LiqV-FINMA Art. 54, 56 Abs. 6, 60,
68, 69, 71, 73, 74, 76 and 80. `SwissLaw.ERV.LargeExposurePositions`, the
RVV-FINMA: connected counterparties, the intragroup limit, netting by rank,
central counterparties, covered bonds, look-through, collateral exemptions and
the reliefs for categories 4 and 5.

**Formalized for 2029:** `SwissLaw.ERV.Software`, ERV Art. 32 Abs. 1 Bst. c,
Abs. 2bis and Art. 66 Abs. 6: software of systemically important banks.

**Document checker** reports, for each citation, the first date ahead on which
it fails or is reworded.

**Document checker** (`tools/check_document.py`). Reads a policy, procedure
or memo (PDF, Word, text) and checks each citation of a provision and of a
FINMA circular against the law in force and the law of 1 January 2027: fails
now, fails then, reworded then, not yet in force, paragraph omitted, earlier
act, unknown act, circular not in force or repealed. Documents and results
stay local. Over FINMA's 32 circulars it agrees with `tools/circulars.py` on
every failing and imprecise citation, and finds 18 citations of circulars no
longer in force. Regression test: the invented example in
`data/document-example/` (`--selftest`, run by `tools/pipeline.sh`).

## v0.5.0 — 2026-12-11

**The law on 1 January 2027** (`tools/upcoming.py`, `tools/upcoming.json`,
`SwissLaw/Gen/Upcoming.lean`, `SwissLaw/Gen/Upcoming/`, `sources/upcoming/`,
the «1 January 2027» tab of `views.html`). The versions of 2027 of the FINMAG,
BankV, ERV, LiqV, GwV-FINMA, FinfraV and FINMA-GebV, and the new RVV-FINMA and
LiqV-FINMA, are generated and checked like the law in force and compared with
it: no citation that resolves today fails, no formalized provision is
repealed, three are reworded. FINMA circulars 2013/7, 2015/2 and 2019/1 are
marked as repealed on that date. `tools/fetch.py --upcoming` fetches the XML.

**Formalized for 2027:** BankV Art. 42b (the balances of privileged deposits),
GwV-FINMA Art. 56 Abs. 2 (doubts about control), ERV Art. 100 Abs. 5bis
(large positions towards banks), and the new module
`SwissLaw.LiqV.StableDeposits` (LiqV Art. 16 Abs. 3bis–3ter, LiqV-FINMA
Art. 46, 47, 50). Each is checked against the text of 2027 and sits next to
the version in force.

**BV** updated to the version of 8 March 2026 (Art. 99 Abs. 1bis and 2bis:
the franc and the supply of cash). The project had used the version of
3 March 2024 (CORRECTIONS.md).

**Resolver:** a cited title that runs past the window read after a citation
(«… der Verordnung der FINMA vom 6. März 2024 über die Kreditrisiken der
Banken und Wertpapierhäuser (KreV-FINMA)») is now kept whole up to its
parenthesis; MarV-FINMA Art. 10 Abs. 2 Bst. b is identified as citing the
KreV-FINMA. FINMA's task map recognises an ordinance resting on an act as a
whole.

**Golden numbers:** subdivisions 13,085 → 13,087, amendment events 1,375 →
1,376, external citations identified 1,863 → 1,866, citations into the acts
1,382 → 1,385; new: the counts of the law of 2027. The 99 findings are
unchanged.

## v0.4.0 — 2026-12-11

Sources added: OffV-FINMA 2026-09-24; HBEV-FINMA 2025-01-01; LROV-FINMA
2025-01-01; KreV-FINMA 2026-10-05; MarV-FINMA 2025-01-01; InsV-FINMA
2025-10-01; AVO-FINMA 2024-09-01; FINMA audit ordinance 2025-04-04; FINMA
data ordinance 2023-09-01; FINMA staff data ordinance 2021-10-01. The 27
earlier sources are unchanged.

**Correction of v0.3.0.** v0.3.0 said it included every FINMA ordinance in
force. It missed ten, among them the five on capital adequacy of 2024 and the
insolvency ordinance of 2025 (CORRECTIONS.md). They are now included: 37 acts,
all 17 FINMA ordinances in force.

**FINMA circulars** (`tools/fetch_finma.py`, `tools/circulars.py`,
`SwissLaw/Gen/Circulars.lean`, `data/circulars.json`): the 32 circulars in
force, with their dates, stated legal bases and the citations of the acts in
their text; no text of the circulars. 16 citations do not resolve (README).
The FINMA tab of `views.html` lists them, and the task map now shows tasks
named by a circular.

**FINMA's tasks:** of 141, FINMA ordinances name 84 (34 in v0.3.0), circulars
alone 25, neither 32.

**Resolver** (CORRECTIONS.md): the index of acts in force missed 658 acts;
21 citations had been credited to the act against undeclared work and 9 to an
international exchange of notes. 99 findings, as in v0.3.0.

**Golden numbers:** acts 27 → 37, articles 2,637 → 3,208, subdivisions
10,721 → 13,085, internal citations 1,580 → 1,840, external citations 1,549
→ 1,931 (identified 1,496 → 1,863), delegations 1,081 → 1,387, defined terms
52 → 62; new: the circulars and the FINMA task counts.

## v0.3.0 — 2026-12-11

Sources added: KKV 2025-11-25; KKV-FINMA 2021-01-01; FINIV 2025-01-01;
FINIV-FINMA 2021-01-01; RelV-FINMA 2020-01-01; ABV-FINMA 2015-01-01;
FinfraV-FINMA 2023-02-01; the ordinance to the FINMAG 2020-02-01; FINMA-GebV
2024-03-01; FINMA-PV 2015-01-01; AOV 2020-01-01; FINMA staff ordinance
2015-07-01. The 15 earlier sources are unchanged.

**FINMA's rules**
- Every FINMA ordinance in force in the federal collection, with the Federal
  Council ordinances above them and FINMA's own framework, including its staff
  ordinance: 27 acts in all.
  Structure, citations, delegations, languages, versions, findings and the
  explorer cover them like the others.
- FINMA's rule-making tasks (`tools/finma_tasks.py`, `SwissLaw/Gen/FinmaTasks.lean`,
  a new tab in `views.html`): 141 paragraphs give FINMA rules to make; FINMA
  ordinances name 34 of them as their basis.
- FINMA circulars are not included (README, «FINMA's own rules»).

**Meaning layer**
- `SwissLaw.KAG.Diversification` (KKV Art. 78, 82, 83): a fully invested
  securities fund holds at least 16 issuers, an index fund at least 5, a fund
  in public issuers at least 3; each bound is attained.
- `SwissLaw.FINMAG.Levy` (FINMA-GebV Art. 8, 9, 13, 16): hourly rate,
  surcharge, refund threshold, and the base levy for groups of banks.

**Findings** (99, from 79): 10 proved citation faults in the new acts (among
them FINMA-GebV citing a repealed letter of FINMAG Art. 15, FINIV Art. 90
applying a repealed BankG Art. 24, and KKV basis lines citing KAG provisions
gone before 2020); 2 citations of the Bankenverordnung of 1972 in ABV-FINMA;
6 spent transitional deadlines; 2 structural differences of the Italian
ABV-FINMA. Summaries of citation faults now say what is wrong in words.

**Corrections** (CORRECTIONS.md): the citation resolver, the language
comparison and the article suffixes. For the 15 earlier acts, 31 citations
moved from «other act» to «own act» and one citation of an earlier version is
no longer counted. Their 79 findings are the same as in v0.2.0.

**Findings explorer** (`docs/findings.html`, data from `tools/explore.py`):
every finding with its text, theorem, detector and second reading; filters,
search, keyboard navigation and a link per finding. CI checks its data.

**Golden numbers** moved with the 12 acts: acts 15 → 27, articles 1,836 →
2,637, subdivisions 7,558 → 10,721, internal citations 1,152 → 1,580,
external citations 993 → 1,549, delegations 522 → 1,081, defined terms 31 →
52; per-act coverage entries for the new acts.

## v0.2.0 — 2026-12-09

Sources: BV 2024-03-03; FINMAG 2025-04-01; BankG, GwG, GwV, FINIG, FIDLEG, KAG
2026-10-01; BankV, LiqV, FinfraV 2025-01-01; ERV 2025-01-24; GwV-FINMA
2023-01-01; FIDLEV 2022-01-01; FinfraG 2024-02-01.

**Meaning layer**

- BankG: licence, deposit protection, secrecy and systemic importance.
- ERV: large exposures, systemically important banks and the simplified regime.
- FIDLEG: prospectus and third-party payments.
- KAG: qualified investors.
- FINMAG: supervision.
- FINIG: licence cascade and capital.
- FinfraG: holdings and takeovers, derivatives, market abuse.
- GwG: due diligence and reporting.
- A penal table across eight acts.
- BV: revision routes and logic findings.
- Time limits: working days, Easter, suspension.
- Every module has an in-force theorem.

**Structure**

- Citations of other acts are resolved against the collection in force and checked into the 15 acts (`Gen.CrossRefs`).
- The delegation norms of the ordinances are checked.
- New data: defined terms and their uses, the amendment history from the footnotes, French and Italian structural comparison, and diffs between consolidated versions.

**Rules layer** (`Gen.Norms`)

- One rule per subdivision in force of every cited article, with coverage theorems.
- Overrides stated in set phrases.

**Findings**

- Typed by family and basis.
- Proved findings carry their theorem.
- Every curated finding has a recorded second reading.

**Verification**

- Quotation check.
- Source manifest.
- Independent recount.
- Golden numbers.
- Mutation test.
- Calendar against Python `datetime`.
- Module-import check.

**Interfaces**

- `lake exe swisslaw` (JSON CLI).
- `lake exe api`, with `docs/api.html`.
- `docs/views.html` with seven views.
- Static charts.
- A video rendered from data.

**Corrections**

- Article ranges, letter ranges and combined labels.
- Citation recognition.
- Annexes in the source texts.
- Five quotations.

See `CORRECTIONS.md`. Changed counts: 1 776 → 1 836 articles.

## v0.1.0 — 2026-12-09

- Federal Constitution: cantons, political rights, majorities, the Federal Assembly, referendums, revision.
- Structural layer for 15 acts, with kernel-checked internal citations.
- FIDLEG client segmentation and conduct.
- ERV capital.
- LiqV ratios.
- Explorer and calculators checked against Lean.
