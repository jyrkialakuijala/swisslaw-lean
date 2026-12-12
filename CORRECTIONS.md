# Corrections

Errors found in published work, and errors caught before publication by the
project's own checks. Newest first.

## 2026-12-12 (unreleased)

- **GwV-FINMA Art. 5 Abs. 1 Bst. a cited the wrong act.** From v0.1.0 the
  generator assigned «die Grundsätze nach den Artikeln 7 und 8» to the GwG,
  because the list introduction reads «die folgenden Prinzipien des GwG und
  dieser Verordnung». The articles are those of the chapter «Grundsätze» of the
  GwV-FINMA (Art. 7 and 8, prohibited assets and relationships); the GwG's
  Art. 7 and 8 are on documentation and organisation. An introduction that also
  names the act itself no longer decides the act. Found by the independent
  reading of citations (`tools/recite.py`), written after the hazard analysis.
  Two citations move from external to internal; no finding is affected.

## 2026-12-11 (v0.5.0)

- **The BV was out of date.** v0.1.0 to v0.4.0 used the BV of 3 March 2024;
  the version of 8 March 2026, which adds Art. 99 Abs. 1bis and 2bis (the
  franc, the supply of cash), had been in force for nine months. No formalized
  provision and no finding is affected. Fetching every act's versions for the
  2027 check found it: `tools/fetch.py --upcoming` now reports every version in
  force that is newer than the one used, and fails.

## 2026-12-11 (v0.4.0)

### In v0.3.0

- **«Every FINMA ordinance in force» was wrong.** The project's index of
  acts in force (`tools/srindex.py`) asked Fedlex for entries with an
  in-force status and an SR number. Entries created since 2024 often carry
  neither: the status is missing and the SR number is only in the
  classification. 658 acts in force were missing from the index, among them
  ten FINMA ordinances: OffV-FINMA, HBEV-FINMA, LROV-FINMA, KreV-FINMA,
  MarV-FINMA (capital adequacy, 2024), InsV-FINMA (insolvency, 2025), the new
  AVO-FINMA, the audit ordinance and two data ordinances. The searches made
  to check the claim used the same fields and missed them too. The index now
  reads the SR number from the classification and decides «in force» from
  the dates where the status is missing (5,373 acts, none dropped).
- **«Bundesgesetz» as a name.** The resolver takes the name in parentheses
  in an act's title as a name of that act. For «(Bundesgesetz gegen die
  Schwarzarbeit, BGSA)» that was the word «Bundesgesetz», so 21 citations of
  the form «Artikel 82 des Bundesgesetzes vom 25. Juni 1982 über die
  berufliche …» were credited to the BGSA. Generic words are no longer names,
  and a title with its date or subject now identifies the act (BVG, SchKG,
  AHVG, VStrR and others). For the same reason 9 citations had been credited
  to an exchange of notes with the EU (SR 0.362.380.030); they belong to the
  MGwV, the GwG, BVV 3 and the VASR, one to the ERV itself, and one names an
  ordinance no longer in force (KKV Art. 144 Abs. 4).
- **List introductions.** An act cited inside a list introduction was taken
  as the act of all its items: ERV Art. 72f Abs. 2 Bst. c («Artikel 72c
  Absatz 3») and KAG Art. 110 Abs. 1 Bst. b («Artikel 10 Absatz 3») are
  citations of the ERV and the KAG themselves. The rule now applies only when
  no citation stands between the act and the end of the introduction.

None of these moved a finding: the 99 findings of v0.3.0 are unchanged.

## 2026-12-11

Adding the FINMA ordinances and the ordinances around them (12 acts) exposed
errors in the citation resolver. On the new acts they produced 28 citation
faults that were false or credited to the wrong act; all were caught before
publication. Four of the errors
also affected the 15 acts already published.

### In the published layers (up to v0.2.0)

- **Citations of the act's own articles credited to another act.** 31 citations in FINMAG, ERV, GwG, FIDLEG and KAG were read as citations of another act and are now internal; all of them resolve. Examples:
  - FIDLEG Art. 22 Abs. 2 «im Beraterregister (Art. 29)» was read as FINMAG Art. 29;
  - KAG Art. 118d Bst. b «… der FINMA … zusprechen (Art. 7 Abs. 4 …)» had no act at all.

  Causes:
  - «FINMA» was taken for an act's abbreviation (and matched from its second letter, «INMA»);
  - an act named earlier in the sentence was attached across a finite verb («Banken nach FINIG können … (Art. 14 Abs. 1 Bst. a)»).
- **A citation of an earlier version of the OR** in FIDLEV Art. 109 Abs. 2 Bst. a («in der Fassung vom 16. Dezember 2005 (Art. 652a)») was counted as a current citation of another act. Citations of an earlier version are now neither checked nor counted.
- **Implicit citations counted twice.** FinfraV Art. 58n Bst. a and b cite «Artikel 73a Absatz 1 Buchstabe b oder c» without naming the act (the basis line names the FinfraG); each target was counted twice. With the two items above, the citations into the project's acts change for three acts: FinfraV 134 → 130, FIDLEG 21 → 20, FIDLEV 101 → 100.
- **Language comparison.** Repealed articles that one language lists one by one and another as a range («Art. 29a–29f») were reported as structural differences. None of the 15 published acts was affected; 21 such false findings on the new acts were caught.

### Caught before publication

- **Own abbreviation as a prefix.** «KKV-FINMA» was read as the KKV's own abbreviation, so «Artikel 1–55 KKV-FINMA» became internal citations of the KKV.
- **«i. V. m.»** did not join two citations. In «Art. 15 Abs. 1 Bst. e i. V. m. Art. 120 Abs. 1 KAG», the first was read as internal.
- **A bare parenthetical** «(Art. 4bis), sowie die BankV» took the act named after the closing bracket.
- **An act not in force named right after a citation** («… Bst. d BEHV») fell back to an act named earlier in the sentence.
- **An implicit citation** (an article the citing act lacks, with a basis line naming the act) re-read the whole citation list against the other act, producing 18 false faults for KKV Art. 126f.
- **Earlier acts of the same name.** ABV-FINMA Art. 1 defines «BankV» as the Bankenverordnung of 17 May 1972; its later «BankV» citations were checked against the BankV of 2014. They are now recorded as citations of the earlier act (2 mechanical findings).
- **Suffixes beyond «decies».** Art. 126z undecies to tredecies KKV became «126z»; see VERIFICATION.md.
- **«des neuen Rechts».** In FINMA staff ordinance Art. 42a Abs. 2, «Artikel 15 … sowie Artikel 25 des neuen Rechts» means the ordinance itself as amended; the five citations were read as citations of an unidentified act.
- **Duplicate deadline.** A date named twice in one paragraph gave two findings with the same id.

## 2026-12-09

### In the published structural layer (commits e37a465 to 922f121)

- **Article ranges.** The generator read the printed number of an article that stands for several («Art. 19–22», «Art. 134 und 135») as one article. As a result:
  - repealed ranges counted as one repealed article;
  - «Art. 134 und 135» became one article «134» in force.

  Corrected counts:

  | Act | Articles | Repealed |
  |---|---|---|
  | BankG | 109 → 117 | 20 → 28 |
  | ERV | 212 → 232 | 14 → 37 |
  | LiqV | 67 → 68 | 8 → 9 |
  | GwG | 70 → 72 | 7 → 9 |
  | GwV-FINMA | 84 → 88 | 4 → 8 |
  | KAG | 166 → 191 | 19 → 44 |

  The ERV and KAG figures include the letter ranges in the next item.
- **Letter ranges.** «Art. 18–18c», «Art. 158a–158e» and «Art. 148k–148m» kept only their end points, so 18a, 18b, 158b–158d and 148l were missing. The independent recount (`tools/recount.py`) found this.
- **Combined repealed labels.** Repealed paragraphs and letters printed together («3 und 4 …», «c.–e. …») were one subdivision with a label such as «34». They are now separate.
- **Citations of other acts read as internal.**
  - «Artikel 68 Absatz 1 der Positionsklasse», «Artikel 46a des Regierungs- und Verwaltungsorganisationsgesetzes», «des bisherigen Rechts» and «des Schlusstitels zum Zivilgesetzbuch» are no longer treated as citations of the citing act.
  - A citation inside parentheses no longer inherits the act named in the sentence that introduces it (BankV Art. 42g).
- **Source texts without annexes.** `sources/*.txt` omitted the annexes (for example ERV Anhang 8, which the capital model uses). They are now rendered, with table rows as «a | b».
- **Quotations.** Five quotations in the hand-written modules did not match the source text word for word: `BV/Referendum.lean` (two), `FIDLEG/Clients.lean`, `FIDLEG/Conduct.lean` and `Money.lean`. They are corrected, and `tools/check_quotes.py` now runs in the audit.

### Caught before publication

- **Curated findings.** The second reading corrected the summary or site of 26 of the 47 first-draft findings. The two most common faults were:
  - the summary claimed more than the named theorem proves;
  - English words appeared inside German quotation marks.

  It disputed two findings, which were withdrawn:
  - **ERV Anhang 9 «not published».** It is published, at the end of the ERV. Only its heading line was missing from the rendering. The docstring of `ERV/Systemic.lean` made the same claim and is corrected.
  - **BankV Art. 5 Abs. 2 Bst. f «has no case left».** Art. 1 Abs. 2 BankG keeps it live.

  See `data/verify/`.
- **French and Italian range words.** The first fix for article ranges treated «à» (French) and «a» (Italian) as «and». They mean «to». This produced 36 false «article missing» language findings. Caught before publication.
- **Transitional provisions flagged as outdated.** FINMAG Art. 59 and 60 name the former Federal Banking Commission on purpose. Transitional articles and chapters are now excluded from the outdated-term detector.
