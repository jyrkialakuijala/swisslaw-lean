import SwissLaw.Money
import SwissLaw.BankG.DepositProtection
import SwissLaw.Gen.Upcoming2027.LiqV
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# Stabile Einlagen ab 1. Januar 2027 — Art. 16 LiqV, Art. 46, 47 und 50 LiqV-FINMA

Sources: Verordnung über die Liquidität der Banken und Wertpapierhäuser
(Liquiditätsverordnung, LiqV) vom 30. November 2012, SR 952.06, version of
1 January 2027; Verordnung der FINMA vom 24. Juni 2026 über die Liquidität der
Banken und Wertpapierhäuser (LiqV-FINMA), SR 952.061, in force from
1 January 2027. Both are formalized here from the texts as they will stand on
that date (`sources/upcoming/`).

In the LCR, a deposit's outflow rate depends on its class (Anhang 2 LiqV).
From 2027 the LiqV itself says which retail deposits are *stable*, and the
LiqV-FINMA, which replaces FINMA circular 2015/2, gives the conditions. This
module decides the class of a deposit and how far the deposit insurance can be
counted. The outflow rates themselves stay inputs, as in `SwissLaw.LiqV.Ratios`.
-/

namespace SwissLaw.LiqV.StableDeposits

/-! ## Who is a retail client, and when a deposit is stable (Art. 16 Abs. 3bis, 3ter) -/

/-- **Art. 16 Abs. 3bis LiqV (2027).** «Privatkundinnen und Privatkunden sind
ausschliesslich natürliche Personen.» -/
def isRetail (naturalPerson : Bool) : Bool := naturalPerson

/-- The facts of a client relationship that Art. 46 Abs. 1 LiqV-FINMA looks at. -/
structure Relationship where
  /-- Months of an active contractual relationship with the bank. -/
  activeMonths : Nat
  /-- A long-term credit relationship with the bank. -/
  longTermCredit : Bool
  /-- The number of the bank's products the client holds besides credits. -/
  otherProducts : Nat
  deriving Repr

/-- **Art. 46 Abs. 1 LiqV-FINMA.** «Eine Kundenbeziehung gilt als etabliert
nach Artikel 16 Absatz 3ter LiqV, wenn die Einlegerin oder der Einleger: a. seit
mindestens 24 Monaten ein aktives Vertragsverhältnis mit der Bank hat; b. eine
langfristige Kreditbeziehung mit der Bank eingegangen ist; oder c. ausser
Krediten mindestens drei weitere Produkte bei der Bank hat.» -/
def Relationship.established (r : Relationship) : Bool :=
  decide (24 ≤ r.activeMonths) || r.longTermCredit || decide (3 ≤ r.otherProducts)

/-- A retail deposit, as the class of Anhang 2 LiqV needs it. -/
structure Deposit where
  naturalPerson : Bool
  /-- «vollständig durch eine Einlagensicherung oder eine gleichwertige Garantie
  einer Zentralregierung gesichert» (*assessment*, together with the cap of
  Art. 46 Abs. 2 LiqV-FINMA below). -/
  fullyInsured : Bool
  transactionAccount : Bool
  relationship : Relationship
  deriving Repr

/-- **Art. 16 Abs. 3ter LiqV (2027).** «Einlagen gelten als stabile Einlagen,
wenn sie vollständig durch eine Einlagensicherung oder eine gleichwertige
Garantie einer Zentralregierung gesichert sind und entweder auf
Transaktionskonten gehalten werden oder Teil einer etablierten Kundenbeziehung
sind.» Reading adopted [LiqV Art. 16 Abs. 3ter]: the class of stable deposits is one of retail deposits
(Anhang 2 Ziff. 1.1), so the depositor must be a natural person. -/
def Deposit.stable (d : Deposit) : Bool :=
  isRetail d.naturalPerson && d.fullyInsured && (d.transactionAccount || d.relationship.established)

/-- A deposit of a company is never a stable retail deposit. -/
theorem company_not_stable (d : Deposit) (h : d.naturalPerson = false) : d.stable = false := by
  simp [Deposit.stable, isRetail, h]

/-- Two years of an active relationship are enough on their own. -/
theorem established_of_24_months (r : Relationship) (h : 24 ≤ r.activeMonths) :
    r.established = true := by
  simp [Relationship.established, h]

/-- Without insurance a deposit is never stable, however long the relationship. -/
theorem uninsured_not_stable (d : Deposit) (h : d.fullyInsured = false) : d.stable = false := by
  simp [Deposit.stable, h]

/-! ## How far the deposit insurance counts (Art. 46 Abs. 2 and 3 LiqV-FINMA) -/

/-- **Art. 46 Abs. 2 LiqV-FINMA.** «Die schweizerische Einlagensicherung kann
bis zur Höhe von 1,6 Prozent der Gesamtsumme der gesicherten Einlagen oder bis
6 Milliarden Franken pro Institut zur Bestimmung der stabilen Einlagen
angerechnet werden.»

Reading adopted [LiqV-FINMA Art. 46 Abs. 2]: the cap is the system commitment of Art. 37h Abs. 3 Bst. b
BankG, 1,6 percent of all secured deposits but at least 6 billion francs
(`SwissLaw.BankG.systemContribution`); «pro Institut» applies it to each bank. -/
def insuranceCap (totalSecured : CHF) : CHF := SwissLaw.BankG.systemContribution totalSecured

/-- Fill the buckets in order, each as far as what is left allows. -/
def allocate : CHF → List CHF → List CHF
  | _, [] => []
  | c, x :: xs => min c x :: allocate (c - min c x) xs

/-- The buckets of Art. 46 Abs. 3, in the order the insurance is counted
against them. -/
structure Buckets where
  /-- Stable retail and small-business deposits with a term of more than 30 days. -/
  retailLong : CHF
  /-- The same with less than 30 days. -/
  retailShort : CHF
  /-- Deposits of other business and wholesale clients. -/
  wholesale : CHF
  deriving Repr

/-- **Art. 46 Abs. 3 LiqV-FINMA.** «Überschreitet die Summe aller gesicherten
Einlagen der Bank die Obergrenze nach Absatz 2, so ist die Einlagensicherung in
nachfolgender Reihenfolge anzurechnen: a. Zuerst sind die stabilen Einlagen von
Privatkundinnen und Privatkunden einschliesslich der Einlagen von
Kleinunternehmen wie folgt anzurechnen: 1. … die Einlagensicherung zuerst den
Einlagen mit einer Laufzeit von mehr als 30 Kalendertagen zuzurechnen.
2. Danach können bis zur Obergrenze Einlagen mit einer Laufzeit von weniger als
30 Kalendertagen zugerechnet werden. b. Anschliessend können bis zur Obergrenze
Einlagen von anderen Geschäfts- und Grosskunden angerechnet werden.»

The amounts of each bucket the insurance covers, in that order. Below the cap
everything is covered, which is the case Abs. 3 does not need to settle. -/
def covered (cap : CHF) (b : Buckets) : List CHF := allocate cap [b.retailLong, b.retailShort, b.wholesale]

/-- The sum of a list of amounts. -/
def total (xs : List CHF) : CHF := xs.foldr (· + ·) 0

/-- The insurance counted is exactly the cap, or everything if less. -/
theorem allocate_total : ∀ (c : CHF) (xs : List CHF), total (allocate c xs) = min c (total xs)
  | _, [] => by simp [allocate, total]
  | c, x :: xs => by
    have ih := allocate_total (c - min c x) xs
    simp only [allocate, total, List.foldr_cons] at *
    rw [ih]; omega

/-- No bucket is covered beyond its amount. -/
theorem allocate_le : ∀ (c : CHF) (xs : List CHF), ∀ p ∈ (allocate c xs).zip xs, p.1 ≤ p.2
  | _, [] => by simp [allocate]
  | c, x :: xs => by
    intro p hp
    simp only [allocate, List.zip_cons_cons, List.mem_cons] at hp
    rcases hp with rfl | hp
    · exact Nat.min_le_right _ _
    · exact allocate_le _ xs p hp

/-- **The order binds**: a later bucket gets anything only once the bucket
before it is fully covered. Applied twice, nothing goes to the wholesale
deposits before both retail buckets are full. -/
theorem allocate_order (c x : CHF) (xs : List CHF) (h : 0 < total (allocate (c - min c x) xs)) :
    min c x = x := by
  rw [allocate_total] at h
  omega

/-! ## Deposits above 1,5 million francs (Art. 50 LiqV-FINMA) -/

/-- **Art. 50 LiqV-FINMA.** «Für Einlagen, die grösser als 1,5 Millionen Franken
nach Anhang 2 Ziffer 1.2 LiqV sind, gilt: a. Einlagen bis 100 000 Franken können
als stabile Einlagen erfasst werden, solange die Obergrenze von 1,6 Prozent der
Gesamtsumme der gesicherten Einlagen oder 6 Milliarden Franken (vgl. Art. 46
Abs. 3) eingehalten ist. b. Weitere 1,4 Millionen Franken können als weniger
stabile Einlagen von Privatkundinnen und Privatkunden erfasst werden. c. Weitere
Einlagen über 1,5 Millionen Franken … müssen unter grossvolumige Einlagen nach
Anhang 2 Ziffer 1.2 LiqV im Liquiditätsnachweis erfasst werden.»

The split of one such deposit: (stable, less stable, large-volume).
`withinCap` says whether the cap of Art. 46 still has room for the first
100 000 francs; if not, they count as less stable. -/
def split (withinCap : Bool) (d : CHF) : CHF × CHF × CHF :=
  let first := min d 100000
  let next := min (d - first) 1400000
  if withinCap then (first, next, d - first - next) else (0, first + next, d - first - next)

/-- The three parts make up the deposit. -/
theorem split_total (w : Bool) (d : CHF) :
    (split w d).1 + (split w d).2.1 + (split w d).2.2 = d := by
  unfold split; cases w <;> simp <;> omega

/-- Only what lies beyond 1,5 million francs is large-volume. -/
theorem split_large (w : Bool) (d : CHF) : (split w d).2.2 = d - 1500000 := by
  unfold split; cases w <;> simp <;> omega

-- A deposit of 2 million francs: 100 000 stable, 1,4 million less stable,
-- 500 000 large-volume.
#guard split true 2000000 == (100000, 1400000, 500000)
#guard split false 2000000 == (0, 1500000, 500000)

/-! ## Term deposits withdrawable early (Art. 47 LiqV-FINMA) -/

/-- **Art. 47 Abs. 2 LiqV-FINMA.** «Als Strafzahlung nach Absatz 1 Buchstabe a
gilt eine Zahlung, die sich zusammensetzt aus: a. einer Entschädigung für den
Zinsverschlechterungsschaden aufgrund des gegenüber der vertraglichen
Restlaufzeit frühzeitigen Abzugs der Einlage; und b. mindestens 200
Basispunkten auf die Einlage.» `compensation` is the loss of interest
(*assessment*). -/
def isPenalty (deposit compensation payment : CHF) : Prop :=
  compensation ≤ payment ∧ atLeastRate (payment - compensation) deposit 200

instance (d c p : CHF) : Decidable (isPenalty d c p) := by unfold isPenalty; infer_instance

/-- **Art. 47 Abs. 1 LiqV-FINMA**: a deposit withdrawable within 30 days by a
special right of termination is not treated as due within 30 days when a
penalty threatens «die einen Abzug hinreichend unwahrscheinlich macht» (*assessment*,
`deterrent`) «und b. der Zins auf die Einlage ausschliesslich bis zum Datum des
Abzugs der Einlage angerechnet wird». -/
def notDueWithin30 (deposit compensation payment : CHF) (deterrent interestToWithdrawal : Bool) : Bool :=
  decide (isPenalty deposit compensation payment) && deterrent && interestToWithdrawal

-- One million francs withdrawn early with a loss of interest of 5 000: the
-- payment must reach 25 000, the 5 000 plus 200 basis points.
#guard decide (isPenalty 1000000 5000 25000)
#guard !decide (isPenalty 1000000 5000 24999)

/-! ## Worked case (invented parties) -/

/-- Client K, a natural person, salary account for 30 months, fully insured. -/
def clientK : Deposit :=
  { naturalPerson := true, fullyInsured := true, transactionAccount := false,
    relationship := { activeMonths := 30, longTermCredit := false, otherProducts := 0 } }

#guard clientK.stable
-- The same account of Company L is not a retail deposit at all.
#guard !({ clientK with naturalPerson := false } : Deposit).stable
-- A client of ten months with a mortgage and no transaction account: established.
#guard ({ clientK with relationship := ⟨10, true, 0⟩ } : Deposit).stable
-- A bank with 8 billion of retail term deposits, 3 billion short-term and
-- 2 billion wholesale, in a system with 500 billion of secured deposits: the
-- cap is 8 billion, all of it on the term deposits.
#guard insuranceCap 500000000000 == 8000000000
#guard covered (insuranceCap 500000000000) ⟨8000000000, 3000000000, 2000000000⟩ ==
    [8000000000, 0, 0]

/-- Every provision formalized here is in force in the generated structures of
the LiqV and the LiqV-FINMA of 1 January 2027. -/
theorem stableDeposits_provisions_in_force :
    Gen.Upcoming2027.LiqV.act.allInForce [("16", "3bis"), ("16", "3ter")] = true ∧
    Gen.Upcoming2027.LiqV_FINMA.act.allInForce
      [("46", "1/a"), ("46", "1/b"), ("46", "1/c"), ("46", "2"), ("46", "3/a/1"), ("46", "3/a/2"),
       ("46", "3/b"), ("47", "1/a"), ("47", "1/b"), ("47", "2/a"), ("47", "2/b"), ("50", "a"),
       ("50", "b"), ("50", "c")] = true := by
  constructor <;> decide +kernel

end SwissLaw.LiqV.StableDeposits
