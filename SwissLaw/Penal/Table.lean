import SwissLaw.Money
import SwissLaw.Gen.BV
import SwissLaw.Gen.BankG
import SwissLaw.Gen.FINMAG
import SwissLaw.Gen.GwG
import SwissLaw.Gen.FIDLEG
import SwissLaw.Gen.FINIG
import SwissLaw.Gen.KAG
import SwissLaw.Gen.FinfraG

/-!
# Strafbestimmungen der Finanzmarktgesetze — eine Tabelle

Sources (each in the version of its generated structure):
* Bundesverfassung (BV), SR 101, version of 3 March 2024: Art. 95 Abs. 3 Bst. d;
* Bankengesetz (BankG), SR 952.0, version of 1 October 2026: Art. 46–49;
* Finanzmarktaufsichtsgesetz (FINMAG), SR 956.1, version of 1 April 2025:
  Art. 44–48 and 50;
* Geldwäschereigesetz (GwG), SR 955.0, version of 1 October 2026: Art. 37–38;
* Finanzdienstleistungsgesetz (FIDLEG), SR 950.1, version of 1 October 2026:
  Art. 89–92;
* Finanzinstitutsgesetz (FINIG), SR 954.1, version of 1 October 2026:
  Art. 69–71;
* Kollektivanlagengesetz (KAG), SR 951.31, version of 1 October 2026:
  Art. 148–149;
* Finanzmarktinfrastrukturgesetz (FinfraG), SR 958.1, version of 1 February
  2024: Art. 147–156.

The other acts of the collection (BankV, ERV, LiqV, GwV, GwV-FINMA, FIDLEV,
FinfraV) contain no penal provisions.

One row per sanction clause: the intentional offence, an aggravated variant
(«Vermögensvorteil»), and the negligent variant each have their own row. The
table is regular, so that it can feed a chart: every row has the same fields,
and amounts are whole francs (0 = not provided for).

The category follows the Swiss Criminal Code (StGB; proved against its Art. 10 and
103 in `Penal.MoneyLaundering.table_follows_art10`):
an offence punishable by a custodial sentence of more than three years is a
felony (Verbrechen, Art. 10 Abs. 2 StGB), one punishable by a custodial
sentence of up to three years or by a monetary penalty (Geldstrafe) a
misdemeanour (Vergehen, Art. 10 Abs. 3 StGB), and one punishable by a fine
(Busse) only a contravention (Übertretung, Art. 103 StGB).
-/

namespace SwissLaw.Penal

/-- The acts that contain penal provisions. -/
inductive Statute where
  | BV | BankG | FINMAG | GwG | FIDLEG | FINIG | KAG | FinfraG
  deriving DecidableEq, Repr

def Statute.all : List Statute := [.BV, .BankG, .FINMAG, .GwG, .FIDLEG, .FINIG, .KAG, .FinfraG]

/-- The generated structure of each act. -/
def Statute.act : Statute → Fedlex.Act
  | .BV => Gen.BV.act
  | .BankG => Gen.BankG.act
  | .FINMAG => Gen.FINMAG.act
  | .GwG => Gen.GwG.act
  | .FIDLEG => Gen.FIDLEG.act
  | .FINIG => Gen.FINIG.act
  | .KAG => Gen.KAG.act
  | .FinfraG => Gen.FinfraG.act

/-- Intent («vorsätzlich») or negligence («fahrlässig»). -/
inductive Mens where
  | intent
  | negligence
  deriving DecidableEq, Repr

/-- Art. 10 and 103 StGB. -/
inductive Category where
  /-- Verbrechen. -/
  | felony
  /-- Vergehen. -/
  | misdemeanour
  /-- Übertretung. -/
  | contravention
  deriving DecidableEq, Repr

/-- Who prosecutes and judges.

* **Art. 50 Abs. 1 FINMAG.** «Für die Widerhandlungen gegen die
  Strafbestimmungen dieses Gesetzes oder der Finanzmarktgesetze ist das
  Bundesgesetz vom 22. März 1974 über das Verwaltungsstrafrecht anwendbar,
  soweit das vorliegende Gesetz oder die Finanzmarktgesetze nichts anderes
  bestimmen. Verfolgende und urteilende Behörde ist das EFD.»
* **Art. 47 Abs. 6 BankG**, **Art. 69 Abs. 6 FINIG**, **Art. 156 Abs. 2
  FinfraG**: breaches of professional secrecy go to the cantons.
* **Art. 156 Abs. 1 FinfraG.** «Verfolgung und Beurteilung der Handlungen nach
  den Artikeln 154 und 155 unterstehen der Bundesgerichtsbarkeit.» -/
inductive Authority where
  /-- The Federal Department of Finance, under administrative criminal law. -/
  | efd
  | cantons
  /-- Federal criminal jurisdiction. -/
  | federal
  /-- Not stated (the constitutional provision). -/
  | unspecified
  deriving DecidableEq, Repr

/-- One sanction clause. -/
structure Provision where
  statute : Statute
  /-- Article number as in the generated structure. -/
  art : String
  /-- Paragraph path as in the generated structure; `""` for the whole
  article. -/
  para : String
  /-- Short English description of the offence. -/
  offence : String
  mens : Mens
  /-- Maximum custodial sentence in years; 0: none. -/
  custodyYears : Nat
  /-- A monetary penalty (Geldstrafe) may be imposed. -/
  monetaryPenalty : Bool
  /-- Maximum fine (Busse) in francs; 0: none. -/
  maxFine : CHF
  category : Category
  authority : Authority
  deriving DecidableEq, Repr

/-- An intentional offence punished «mit Freiheitsstrafe bis zu … oder
Geldstrafe». -/
def custodial (st : Statute) (art para offence : String) (years : Nat) (cat : Category)
    (auth : Authority := .efd) : Provision :=
  ⟨st, art, para, offence, .intent, years, true, 0, cat, auth⟩

/-- An offence punished «mit Busse bis zu …». -/
def fine (st : Statute) (art para offence : String) (m : Mens) (amount : CHF)
    (auth : Authority := .efd) : Provision :=
  ⟨st, art, para, offence, m, 0, false, amount, .contravention, auth⟩

/-! ## The rows, by act -/

/-- **Art. 95 Abs. 3 Bst. d BV.** «Widerhandlung gegen die Bestimmungen nach den
Buchstaben a–c wird mit Freiheitsstrafe bis zu drei Jahren und Geldstrafe bis
zu sechs Jahresvergütungen bestraft.»

The only provision of the table in which the custodial sentence and the
monetary penalty are cumulative («und»), and the only one whose monetary
penalty is measured in annual remuneration. It is addressed to the legislature,
and names no authority. -/
def bv : List Provision :=
  [custodial .BV "95" "3/d" "Breach of the rules on executive pay in listed companies" 3
    .misdemeanour .unspecified]

/-- **Art. 46–49 BankG.**

* Art. 46 Abs. 1 and 47 Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder
  Geldstrafe wird bestraft, wer vorsätzlich: …»
* Art. 47 Abs. 1bis: «Mit Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe
  wird bestraft, wer sich oder einem anderen durch eine Handlung nach Absatz 1
  Buchstabe a oder c einen Vermögensvorteil verschafft.»
* Art. 46 Abs. 2 and 47 Abs. 2: «Wer fahrlässig handelt, wird mit Busse bis zu
  250 000 Franken bestraft.»
* Art. 49 Abs. 1: «Mit Busse bis zu 500 000 Franken wird bestraft, wer
  vorsätzlich: …»; Abs. 2: «Wer fahrlässig handelt, wird mit Busse bis zu
  150 000 Franken bestraft.»

Art. 48 is empty in this version. -/
def bankG : List Provision :=
  [custodial .BankG "46" "1" "Unauthorised deposit-taking, books, accounts" 3 .misdemeanour,
   fine .BankG "46" "2" "Unauthorised deposit-taking, books, accounts" .negligence 250000,
   custodial .BankG "47" "1" "Breach of banking secrecy" 3 .misdemeanour .cantons,
   custodial .BankG "47" "1bis" "Breach of banking secrecy for financial gain" 5 .felony .cantons,
   fine .BankG "47" "2" "Breach of banking secrecy" .negligence 250000 .cantons,
   fine .BankG "49" "1" "Misuse of the term bank, missing reports, advertising" .intent 500000,
   fine .BankG "49" "2" "Misuse of the term bank, missing reports, advertising" .negligence 150000]

/-- **Art. 44–48 FINMAG.**

* Art. 44–47 Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder Geldstrafe
  wird bestraft, wer vorsätzlich …»; Abs. 2 each: «Wer fahrlässig handelt, wird
  mit Busse bis zu 250 000 Franken bestraft.»
* Art. 48: «Mit Busse bis zu 100 000 Franken wird bestraft, wer einer von der
  FINMA unter Hinweis auf die Strafdrohung dieses Artikels ergangenen
  rechtskräftigen Verfügung oder einem Entscheid der Rechtsmittelinstanzen
  vorsätzlich nicht Folge leistet.» -/
def finmag : List Provision :=
  [custodial .FINMAG "44" "1" "Activity without licence or registration" 3 .misdemeanour,
   fine .FINMAG "44" "2" "Activity without licence or registration" .negligence 250000,
   custodial .FINMAG "45" "1" "False information to supervisors" 3 .misdemeanour,
   fine .FINMAG "45" "2" "False information to supervisors" .negligence 250000,
   custodial .FINMAG "46" "1" "Gross breach of duty by an appointed agent" 3 .misdemeanour,
   fine .FINMAG "46" "2" "Gross breach of duty by an appointed agent" .negligence 250000,
   custodial .FINMAG "47" "1" "Audit of the annual accounts not carried out" 3 .misdemeanour,
   fine .FINMAG "47" "2" "Audit of the annual accounts not carried out" .negligence 250000,
   fine .FINMAG "48" "" "Disregard of a FINMA ruling" .intent 100000]

/-- **Art. 37–38 GwG.**

* Art. 37 Abs. 1: «Mit Busse bis zu 500 000 Franken wird bestraft, wer
  vorsätzlich die Meldepflicht nach Artikel 9 verletzt.» Abs. 2: «Wer fahrlässig
  handelt, wird mit Busse bis zu 150 000 Franken bestraft. In leichten Fällen
  verzichtet die zuständige Behörde auf die Strafverfolgung und die
  Bestrafung.»
* Art. 38 Abs. 1: a dealer «wird mit Busse bis zu 100 000 Franken bestraft»;
  Abs. 2: «Handelt sie oder er fahrlässig, so wird sie oder er mit Busse bis zu
  10 000 Franken bestraft.» -/
def gwG : List Provision :=
  [fine .GwG "37" "1" "Breach of the duty to report" .intent 500000,
   fine .GwG "37" "2" "Breach of the duty to report" .negligence 150000,
   fine .GwG "38" "1" "Dealer fails to appoint an audit firm" .intent 100000,
   fine .GwG "38" "2" "Dealer fails to appoint an audit firm" .negligence 10000]

/-- **Art. 89–91 FIDLEG.**

* Art. 89: «Mit Busse bis zu 100 000 Franken wird bestraft, wer vorsätzlich: …»
* Art. 90 Abs. 1 and Art. 91: «Mit Busse bis zu 500 000 Franken wird bestraft,
  wer vorsätzlich: …»
* Art. 90 Abs. 2: «Mit Busse bis zu 100 000 Franken wird bestraft, wer
  vorsätzlich das Basisinformationsblatt nicht vor der Zeichnung oder vor dem
  Vertragsabschluss zur Verfügung stellt.»

Art. 92: «Die Artikel 89–91 gelten nicht für nach Artikel 3 FINMAG
Beaufsichtigte und für Personen, die für sie tätig sind.» -/
def fidleg : List Provision :=
  [fine .FIDLEG "89" "" "Breach of the rules of conduct" .intent 100000,
   fine .FIDLEG "90" "1" "False or late prospectus or key information document" .intent 500000,
   fine .FIDLEG "90" "2" "Key information document not provided in time" .intent 100000,
   fine .FIDLEG "91" "" "Unauthorised offering of financial instruments" .intent 500000]

/-- **Art. 69–71 FINIG.**

* Art. 69 Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder Geldstrafe wird
  bestraft, wer vorsätzlich: …»; Abs. 2: «Mit Freiheitsstrafe bis zu fünf
  Jahren oder Geldstrafe wird bestraft, wer sich oder einem anderen durch eine
  Handlung nach Absatz 1 Buchstabe a oder c einen Vermögensvorteil
  verschafft.»; Abs. 3: «Wer fahrlässig handelt, wird mit Busse bis zu
  250 000 Franken bestraft.»
* Art. 70 and 71: «Mit Busse bis zu 500 000 Franken wird bestraft, wer
  vorsätzlich: …» -/
def finig : List Provision :=
  [custodial .FINIG "69" "1" "Breach of professional secrecy" 3 .misdemeanour .cantons,
   custodial .FINIG "69" "2" "Breach of professional secrecy for financial gain" 5 .felony
     .cantons,
   fine .FINIG "69" "3" "Breach of professional secrecy" .negligence 250000 .cantons,
   fine .FINIG "70" "" "Misleading name, missing reports to FINMA" .intent 500000,
   fine .FINIG "71" "" "Breach of record-keeping and reporting duties" .intent 500000]

/-- **Art. 148–149 KAG.**

* Art. 148 Abs. 1: «Mit Freiheitsstrafe bis zu drei Jahren oder mit
  Geldstrafe wird bestraft, wer vorsätzlich: …»; Abs. 2: «Wer fahrlässig
  handelt, wird mit Busse bis zu 250 000 Franken bestraft.»
* Art. 149 Abs. 1: «Mit Busse bis zu 500 000 Franken wird bestraft, wer
  vorsätzlich: …» Abs. 2 and 3 are repealed: negligence is not punishable. -/
def kag : List Provision :=
  [custodial .KAG "148" "1" "Unauthorised collective scheme, false reports" 3 .misdemeanour,
   fine .KAG "148" "2" "Unauthorised collective scheme, false reports" .negligence 250000,
   fine .KAG "149" "1" "Misleading name or advertising, missing reports" .intent 500000]

/-- **Art. 147–155 FinfraG.**

* Art. 147 Abs. 1, 154 Abs. 1 and 155 Abs. 1: «Mit Freiheitsstrafe bis zu drei
  Jahren oder Geldstrafe wird bestraft, wer …»
* Art. 147 Abs. 2: «Mit Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe wird
  bestraft, wer sich oder einem anderen durch eine Handlung nach Absatz 1
  Buchstabe a oder c einen Vermögensvorteil verschafft.» Art. 154 Abs. 2 and
  155 Abs. 2: «Mit Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe wird
  bestraft, wer durch eine Handlung nach Absatz 1 einen Vermögensvorteil von
  mehr als einer Million Franken erzielt.»
* Art. 154 Abs. 3: «Mit Freiheitsstrafe bis zu einem Jahr oder Geldstrafe wird
  bestraft, wer sich oder einem anderen einen Vermögensvorteil verschafft, indem
  er eine Insiderinformation … dazu ausnützt, …»
* Art. 154 Abs. 4: «Mit Busse wird bestraft, wer nicht zu den Personen nach den
  Absätzen 1–3 gehört …» Reading adopted [FinfraG Art. 154 Abs. 4]: no amount is stated, so the general
  maximum of the StGB for fines applies, 10 000 francs (Art. 106 Abs. 1 StGB).
* Art. 148, 149, 152a Abs. 1, 153 Abs. 1: «Mit Busse bis zu 500 000 Franken wird
  bestraft …»; Art. 150: «Mit Busse bis zu 100 000 Franken wird bestraft …»;
  Art. 151 Abs. 1 and 152: «Mit Busse bis zu 10 Millionen Franken wird
  bestraft …»
* Negligence: Art. 147 Abs. 3 («Busse bis zu 250 000 Franken»), Art. 151 Abs. 2
  («Wer fahrlässig handelt, wird mit Busse bis zu 100 000 Franken bestraft.»),
  Art. 152a Abs. 2 and 153 Abs. 2 («Wer fahrlässig handelt, wird mit Busse bis
  zu 150 000 Franken bestraft.»). -/
def finfraG : List Provision :=
  [custodial .FinfraG "147" "1" "Breach of professional secrecy" 3 .misdemeanour .cantons,
   custodial .FinfraG "147" "2" "Breach of professional secrecy for financial gain" 5 .felony
     .cantons,
   fine .FinfraG "147" "3" "Breach of professional secrecy" .negligence 250000 .cantons,
   fine .FinfraG "148" "" "Misleading name, missing reports to supervisors" .intent 500000,
   fine .FinfraG "149" "" "Breach of record-keeping and reporting duties" .intent 500000,
   fine .FinfraG "150" "" "Breach of derivatives trading duties" .intent 100000,
   fine .FinfraG "151" "1" "Breach of the duty to disclose shareholdings" .intent 10000000,
   fine .FinfraG "151" "2" "Breach of the duty to disclose shareholdings" .negligence 100000,
   fine .FinfraG "152" "" "Failure to make a mandatory offer" .intent 10000000,
   fine .FinfraG "152a" "1" "False offer prospectus" .intent 500000,
   fine .FinfraG "152a" "2" "False offer prospectus" .negligence 150000,
   fine .FinfraG "153" "1" "Target company's report missing or false" .intent 500000,
   fine .FinfraG "153" "2" "Target company's report missing or false" .negligence 150000,
   custodial .FinfraG "154" "1" "Insider dealing by a primary insider" 3 .misdemeanour .federal,
   custodial .FinfraG "154" "2" "Insider dealing, gain above one million francs" 5 .felony
     .federal,
   custodial .FinfraG "154" "3" "Insider dealing by a secondary insider" 1 .misdemeanour .federal,
   fine .FinfraG "154" "4" "Insider dealing by any other person" .intent 10000 .federal,
   custodial .FinfraG "155" "1" "Market manipulation" 3 .misdemeanour .federal,
   custodial .FinfraG "155" "2" "Market manipulation, gain above one million francs" 5 .felony
     .federal]

/-- The whole table. -/
def table : List Provision := bv ++ bankG ++ finmag ++ gwG ++ fidleg ++ finig ++ kag ++ finfraG

#guard table.length == 52

/-! ## Consequences -/

/-- The category the sanction implies (Art. 10 and 103 StGB). -/
def Provision.impliedCategory (p : Provision) : Category :=
  if 3 < p.custodyYears then .felony
  else if 0 < p.custodyYears || p.monetaryPenalty then .misdemeanour
  else .contravention

/-- The recorded category agrees with the sanction, in every row. -/
theorem categories_consistent : table.all (fun p => p.category == p.impliedCategory) = true := by
  decide +kernel

/-- **No contravention carries a custodial sentence** (or a monetary penalty),
and every crime does. -/
theorem contravention_no_custody :
    table.all (fun p => (p.category == .contravention) == (p.custodyYears == 0 && !p.monetaryPenalty))
      = true := by decide +kernel

/-- Every row has either a custodial sentence or a fine, never both: the
table keeps the two scales apart. -/
theorem custody_xor_fine :
    table.all (fun p => (p.custodyYears == 0) != (p.maxFine == 0)) = true := by decide +kernel

/-- The negligent variant is always a contravention. -/
theorem negligence_contravention :
    table.all (fun p => p.mens != .negligence || p.category == .contravention) = true := by
  decide +kernel

/-- `q` is at least as severe as `p`: a longer custodial sentence, or the
same and a fine no lower. A sanction with a custodial sentence outranks any
fine. -/
def Provision.atLeastAsSevere (q p : Provision) : Bool :=
  p.custodyYears < q.custodyYears ||
  (p.custodyYears == q.custodyYears && (!p.monetaryPenalty || q.monetaryPenalty) &&
    p.maxFine ≤ q.maxFine)

/-- The intentional base offence of the same article, if any: the first
intentional row with the same act and article. -/
def intentionalOf (p : Provision) : Option Provision :=
  table.find? (fun q => q.statute == p.statute && q.art == p.art && q.mens == .intent)

/-- **The negligent variant never exceeds the intentional one**: every negligent
row has an intentional counterpart in the same article that is at least as
severe. -/
theorem negligence_le_intent :
    table.all (fun p => p.mens != .negligence ||
      match intentionalOf p with
      | some q => q.atLeastAsSevere p
      | none => false) = true := by decide +kernel

/-- The negligent variant is strictly milder in every case, too. -/
theorem negligence_lt_intent :
    table.all (fun p => p.mens != .negligence ||
      match intentionalOf p with
      | some q => q.atLeastAsSevere p && !p.atLeastAsSevere q
      | none => false) = true := by decide +kernel

/-- Whether negligence is punishable under the article. -/
def negligencePunishable (st : Statute) (art : String) : Bool :=
  table.any (fun p => p.statute == st && p.art == art && p.mens == .negligence)

/-- **Finding.** None of the conduct offences of the FIDLEG (Art. 89–91), and
none of Art. 48 FINMAG, Art. 70–71 FINIG, Art. 149 KAG and Art. 148–150, 152
and 154–155 FinfraG, can be committed by negligence; the market offences of
Art. 154–155 FinfraG require intent by their nature. -/
theorem no_negligence :
    [("89" : String), "90", "91"].all (fun a => !negligencePunishable .FIDLEG a) &&
    !negligencePunishable .FINMAG "48" && !negligencePunishable .FINIG "70" &&
    !negligencePunishable .FINIG "71" && !negligencePunishable .KAG "149" &&
    ["148", "149", "150", "152", "154", "155"].all (fun a => !negligencePunishable .FinfraG a)
      = true := by decide +kernel

/-- No provision threatens more than five years; five years is reached only by
the aggravated variants, each of which requires a financial gain. -/
theorem max_custody_five : table.all (fun p => p.custodyYears ≤ 5) = true := by decide +kernel

/-- The felonies of the table. -/
def felonies : List (Statute × String × String) :=
  (table.filter (·.category == .felony)).map fun p => (p.statute, p.art, p.para)

/-- **Interplay with the GwG.** There are exactly five felonies, the aggravated
breaches of professional secrecy and the aggravated market offences. Proceeds
of them are assets that «aus einem Verbrechen … herrühren» in the sense of
Art. 9 Abs. 1 Bst. a Ziff. 2 GwG, and so trigger the duty to report; proceeds of
the basic offences (misdemeanours) do not, except through the qualified tax
offence or the other heads of Art. 9. -/
theorem felonies_eq :
    felonies = [(.BankG, "47", "1bis"), (.FINIG, "69", "2"), (.FinfraG, "147", "2"),
      (.FinfraG, "154", "2"), (.FinfraG, "155", "2")] := by decide +kernel

/-- The highest fines are the 10 million francs of Art. 151 Abs. 1 and 152
FinfraG; everything else stays at or below 500 000 francs. -/
theorem fines_bounded :
    table.all (fun p => p.maxFine ≤ 500000 || (p.statute == .FinfraG &&
      (p.art == "151" || p.art == "152") && p.maxFine == 10000000)) = true := by decide +kernel

/-- **Finding.** The ratio between the negligent and the intentional fine
varies widely: 30 % (BankG Art. 49, GwG Art. 37, FinfraG Art. 152a and 153),
10 % (GwG Art. 38) and 1 % (FinfraG Art. 151). -/
theorem negligence_ratios :
    (fine .GwG "37" "2" "" .negligence 150000).maxFine * 100 = 30 * 500000 ∧
    (10000 : CHF) * 100 = 10 * 100000 ∧
    (100000 : CHF) * 100 = 1 * 10000000 := by decide

/-- **Art. 49 FINMAG**: the firm may be ordered to pay instead of the persons
responsible if «für die Widerhandlungen gegen die Strafbestimmungen dieses
Gesetzes oder der Finanzmarktgesetze eine Busse von höchstens 50 000 Franken in
Betracht fällt». Only two maxima of the table lie at or below that line: those
of GwG Art. 38 Abs. 2 and FinfraG Art. 154 Abs. 4 (the fine actually in view is
what counts, not the maximum). -/
theorem fines_up_to_50000 :
    (table.filter (fun p => p.maxFine != 0 && p.maxFine ≤ 50000)).map (fun p => (p.art, p.para)) =
      [("38", "2"), ("154", "4")] := by decide +kernel

/-- Each cited sanction clause is in force in the generated structure of its
act. -/
theorem penal_provisions_in_force :
    Statute.all.all (fun s => s.act.allInForce
      ((table.filter (·.statute == s)).map fun p => (p.art, p.para))) = true := by decide +kernel

/-- The further provisions cited in the doc comments are in force. -/
theorem penal_other_provisions_in_force :
    Gen.FINMAG.act.allInForce [("49", "b"), ("50", "1")] = true ∧
    Gen.BankG.act.allInForce [("47", "6")] = true ∧
    Gen.FINIG.act.allInForce [("69", "6")] = true ∧
    Gen.FIDLEG.act.allInForce [("92", "")] = true ∧
    Gen.FinfraG.act.allInForce [("156", "1"), ("156", "2")] = true ∧
    Gen.GwG.act.allInForce [("9", "1/a/2")] = true := by decide +kernel

end SwissLaw.Penal
