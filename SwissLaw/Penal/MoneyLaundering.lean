import SwissLaw.Money
import SwissLaw.Penal.Table
import SwissLaw.Gen.StGB

/-!
# Money laundering and lack of diligence — StGB Art. 10, 102, 103, 305bis, 305ter

ROADMAP 70. The GwG prevents what the Criminal Code punishes: money laundering
(Art. 305bis StGB) and the lack of diligence in identifying the beneficial
owner (Art. 305ter). This module gives the two offences and the link to the
penal table of the financial market acts (`SwissLaw.Penal.Table`):

* an asset is laundered only if it derives from a felony (Verbrechen, Art. 10
  Abs. 2: more than three years' custody) or from a qualified tax offence
  (more than 300 000 francs evaded per tax period, Art. 305bis Ziff. 1bis);
* of the 52 sanction clauses of the financial market acts, five are felonies
  and so predicate offences — each the aggravated variant with a financial
  gain (`predicates_in_table`);
* simple money laundering is itself only a misdemeanour; laundering the
  proceeds of laundering is laundering only in a serious case (Ziff. 2);
* an undertaking is punished for money laundering independently of any
  natural person (Art. 102 Abs. 2).
-/

namespace SwissLaw.Penal.MoneyLaundering

open SwissLaw SwissLaw.Penal

/-! ## Categories (Art. 10, 103) -/

/-- **Art. 10 Abs. 2 StGB.** «Verbrechen sind Taten, die mit Freiheitsstrafe von
mehr als drei Jahren bedroht sind.» **Abs. 3**: «Vergehen sind Taten, die mit
Freiheitsstrafe bis zu drei Jahren oder mit Geldstrafe bedroht sind.» **Art. 103**:
«Übertretungen sind Taten, die mit Busse bedroht sind.» -/
def categoryOf (custodyYears : Nat) (monetaryPenalty : Bool) : Category :=
  if 3 < custodyYears then .felony
  else if 0 < custodyYears || monetaryPenalty then .misdemeanour
  else .contravention

/-- The table's categories are those Art. 10 and 103 give. -/
theorem table_follows_art10 :
    table.all (fun p => p.category == categoryOf p.custodyYears p.monetaryPenalty) = true := by
  decide

/-! ## The predicate offence (Art. 305bis Ziff. 1, 1bis, 3) -/

/-- Where the assets come from. -/
inductive Origin where
  /-- An offence with its maximum custodial sentence and whether a monetary
  penalty is provided. -/
  | offence (custodyYears : Nat) (monetaryPenalty : Bool)
  /-- A tax offence under Art. 186 DBG or Art. 59 Abs. 1 StHG, with the tax
  evaded per tax period. -/
  | taxOffence (evadedPerPeriod : CHF)
  deriving Repr, DecidableEq

/-- **Art. 305bis Ziff. 1bis StGB.** «Als qualifiziertes Steuervergehen gelten
die Straftaten nach Artikel 186 des Bundesgesetzes vom 14. Dezember 1990 über
die direkte Bundessteuer und nach Artikel 59 Absatz 1 erstes Lemma des
Bundesgesetzes vom 14. Dezember 1990 über die Harmonisierung der direkten
Steuern der Kantone und Gemeinden, wenn die hinterzogenen Steuern pro
Steuerperiode mehr als 300 000 Franken betragen.» -/
def qualifiedTaxOffence (evaded : CHF) : Bool := decide (300000 < evaded)

/-- **Art. 305bis Ziff. 1** («aus einem Verbrechen oder aus einem qualifizierten
Steuervergehen herrühren») and **Ziff. 3** («wenn die Haupttat im Ausland
begangen wurde und diese auch am Begehungsort strafbar ist»). -/
def predicate (o : Origin) (abroad punishableThere : Bool := false) : Bool :=
  (!abroad || punishableThere) &&
    match o with
    | .offence y m => categoryOf y m == .felony
    | .taxOffence e => qualifiedTaxOffence e

/-- The predicate offences among the sanction clauses of the financial market
acts: the five aggravated variants with financial gain. -/
def tablePredicates : List (Statute × String × String) :=
  (table.filter (fun p => predicate (.offence p.custodyYears p.monetaryPenalty))).map
    (fun p => (p.statute, p.art, p.para))

theorem predicates_in_table :
    tablePredicates =
      [(.BankG, "47", "1bis"), (.FINIG, "69", "2"), (.FinfraG, "147", "2"), (.FinfraG, "154", "2"),
       (.FinfraG, "155", "2")] := by
  decide

/-- Every predicate in the table punishes intent; no negligent offence of the
financial market acts can be a predicate of money laundering. -/
theorem predicates_intentional :
    (table.filter (fun p => predicate (.offence p.custodyYears p.monetaryPenalty))).all
      (·.mens == .intent) = true := by decide

/-- Exactly 300 000 francs evaded is not enough. -/
theorem tax_threshold :
    predicate (.taxOffence 300000) = false ∧ predicate (.taxOffence 300001) = true := by decide

/-! ## The offences themselves -/

/-- **Art. 305bis Ziff. 1**: «… wird mit Freiheitsstrafe bis zu drei Jahren oder
Geldstrafe bestraft.» **Ziff. 2**: «In schweren Fällen ist die Strafe
Freiheitsstrafe bis zu fünf Jahren oder Geldstrafe.» -/
def launderingCustody (serious : Bool) : Nat := if serious then 5 else 3

/-- **Art. 305ter Abs. 1**: «… wird mit Freiheitsstrafe bis zu einem Jahr oder
Geldstrafe bestraft.» -/
def diligenceCustody : Nat := 1

/-- Simple money laundering is a misdemeanour, and so not itself a predicate:
laundering its proceeds is punishable only where the first laundering was a
serious case. The lack of diligence is never a predicate. -/
theorem laundering_of_laundering :
    predicate (.offence (launderingCustody false) true) = false ∧
    predicate (.offence (launderingCustody true) true) = true ∧
    predicate (.offence diligenceCustody true) = false := by decide

/-- **Art. 305bis Ziff. 2.** «Ein schwerer Fall liegt insbesondere vor, wenn der
Täter: a. als Mitglied einer kriminellen oder terroristischen Organisation (Art.
260ter) handelt; b. als Mitglied einer Bande handelt, die sich zur fortgesetzten
Ausübung der Geldwäscherei zusammengefunden hat; c. durch gewerbsmässige
Geldwäscherei einen grossen Umsatz oder einen erheblichen Gewinn erzielt.» The
list is not closed («insbesondere»): `otherSerious` is the court's finding. -/
def serious (organisation gang commercialLargeGain otherSerious : Bool) : Bool :=
  organisation || gang || commercialLargeGain || otherSerious

/-! ## The undertaking (Art. 102) -/

/-- **Art. 102 Abs. 1**: the undertaking «wird … mit Busse bis zu 5 Millionen
Franken bestraft». **Abs. 2**: for the offences listed, including Art. 305bis,
«so wird das Unternehmen unabhängig von der Strafbarkeit natürlicher Personen
bestraft, wenn dem Unternehmen vorzuwerfen ist, dass es nicht alle
erforderlichen und zumutbaren organisatorischen Vorkehren getroffen hat».
Otherwise (Abs. 1) only where the offence cannot be attributed to a natural
person because of deficient organisation. -/
def corporateLiable (laundering attributableToPerson organisationalFault : Bool) : Bool :=
  organisationalFault && (laundering || !attributableToPerson)

def corporateFineCap : CHF := 5000000

/-- «Busse bis zu 5 Millionen Franken», pinned (no rule uses the cap yet). -/
example : corporateFineCap = 5000000 := rfl

theorem laundering_independent_of_person :
    corporateLiable true true true = true ∧ corporateLiable false true true = false := by decide

/-! ## Reporting (Art. 305ter Abs. 2 and the GwG) -/

/-- **Art. 305ter Abs. 2** gives a right to report («sind berechtigt, … zu
melden»); the GwG adds the duty (Art. 9 GwG), whose intentional breach the
table punishes with a fine only. A breach of the duty to report is no
predicate. -/
theorem reporting_breach_no_predicate :
    (table.filter (fun p => p.statute == .GwG)).all
      (fun p => !predicate (.offence p.custodyYears p.monetaryPenalty)) = true := by decide

/-- Every provision cited in this module is in force. -/
theorem stgb_provisions_in_force :
    SwissLaw.Gen.StGB.act.allInForce
      [("10", "2"), ("10", "3"), ("102", "1"), ("102", "2"), ("103", ""), ("305bis", "1"),
       ("305bis", "1bis"), ("305bis", "2"), ("305bis", "3"), ("305ter", "1"), ("305ter", "2")] = true := by
  decide +kernel

end SwissLaw.Penal.MoneyLaundering
