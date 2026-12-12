import SwissLaw.Money
import SwissLaw.Gen.ERV
import SwissLaw.ERV.Capital

/-!
# Risikogewichte nach dem SA-BIZ — ERV Anhang 2, Art. 64–70

The risk weights of the standardised approach by position class and rating
class (ROADMAP 12): the table of Anhang 2, «Positionsklassen nach dem SA-BIZ bei
Verwendung externer Ratings und Risikogewichte», cell by cell, with the rules
that choose the cell: several ratings (Art. 64 Abs. 6), short-term ratings
(Art. 64a), banks without a rating (Art. 68a, 69) and small and medium-sized
enterprises (Art. 70).

The table is the same in the version of 2025 and in that of 1 January 2027.
The mapping of an agency's ratings to the rating classes is the FINMA's
(Art. 64 Abs. 2) and is an input. Weights are in basis points (100 % = 10 000).
-/

namespace SwissLaw.ERV.RiskWeights

open SwissLaw.ERV (Category)

/-- The rating classes of Anhang 2, and «ohne Rating». -/
inductive Rating
  | r1 | r2 | r3 | r4 | r5 | r6 | r7
  | unrated
  deriving DecidableEq, Repr

/-- The sub-classes of unrated banks (Art. 68a): A, B, C, or none assigned
(Art. 69 Abs. 4). -/
inductive Grade
  | a | b | c
  /-- «Art. 69 Abs. 4»: a bank of category 4 or 5 (or 3, for immaterial
  positions) that does not assign sub-classes. -/
  | notAssigned
  deriving DecidableEq, Repr

/-- The project phases of Ziff. 7.1. -/
inductive Phase
  | preOperational
  | operational
  | highQualityOperational
  deriving DecidableEq, Repr

/-- The position classes of Anhang 2, row by row. -/
inductive PositionClass
  /-- 1.1 «Zentralregierungen und Zentralbanken». -/
  | sovereign
  /-- 1.2 Confederation and SNB, in Swiss francs and refinanced in them. -/
  | confederationInFrancs
  /-- 1.3 BIS, IMF, ECB, EU, EFSF, ESM. -/
  | listedSupranational
  /-- 2.1 «Öffentlich-rechtliche Körperschaften». -/
  | publicBody
  /-- 2.2 «Kantone ohne Rating». -/
  | unratedCanton
  /-- 2.3 Other unrated public bodies with taxing power or a full public guarantee. -/
  | unratedTaxingPublicBody
  /-- 3.1 «Multilaterale Entwicklungsbanken». -/
  | mdb
  /-- 3.2 Development banks designated by the FINMA. -/
  | designatedMdb
  /-- 4.1 Banks, original maturity of at most three months (six for
  cross-border trade in goods). -/
  | bankShort
  /-- 4.2 Banks, longer. -/
  | bankLong
  /-- 5.1 Joint institutions of banks recognised by the FINMA. -/
  | jointInstitution
  /-- 5.2 Payment obligations towards the deposit insurer. -/
  | depositInsurer
  /-- 6.1 «Unternehmen». -/
  | corporate
  /-- 6.2 «KMU». -/
  | sme
  /-- 7.1 Project finance. -/
  | projectFinance (p : Phase)
  /-- 7.2 Object finance. -/
  | objectFinance
  /-- 7.3 Commodity trade finance. -/
  | commodityFinance
  /-- 8 Foreign covered bonds; `issuerWeight` is the weight of the issuing
  institution, used without a rating (Ziff. 8.2–8.8). -/
  | coveredBond (issuerWeight : BasisPoints)
  deriving DecidableEq, Repr

/-- The rated columns 1–7 of a row. -/
def rated : PositionClass → Option (List Nat)
  | .sovereign => some [0, 0, 20, 50, 100, 100, 150]
  | .publicBody => some [20, 20, 50, 50, 100, 100, 150]
  | .mdb => some [20, 20, 30, 50, 100, 100, 150]
  | .bankShort => some [20, 20, 20, 20, 50, 50, 150]
  | .bankLong => some [20, 20, 30, 50, 100, 100, 150]
  | .jointInstitution | .corporate | .sme => some [20, 20, 50, 75, 100, 150, 150]
  | .projectFinance _ | .objectFinance | .commodityFinance => some [20, 20, 50, 75, 100, 150, 150]
  | .coveredBond _ => some [10, 10, 20, 20, 50, 50, 100]
  | _ => none

/-- The column «ohne Rating», or the fixed weight («fest»), in percent. For
banks, the column of the sub-class. -/
def unratedPct (c : PositionClass) (g : Grade := .a) : Option Nat :=
  match c with
  | .sovereign => some 100
  | .confederationInFrancs | .listedSupranational | .designatedMdb => some 0
  | .publicBody => some 100
  | .unratedCanton | .depositInsurer => some 20
  | .unratedTaxingPublicBody => some 50
  | .mdb => some 50
  | .bankShort => some (match g with | .a => 20 | .b => 50 | .c => 150 | .notAssigned => 35)
  | .bankLong => some (match g with | .a => 40 | .b => 75 | .c => 150 | .notAssigned => 60)
  | .jointInstitution | .corporate => some 100
  | .sme => some 85
  | .projectFinance .preOperational => some 130
  | .projectFinance .operational => some 100
  | .projectFinance .highQualityOperational => some 80
  | .objectFinance | .commodityFinance => some 100
  | .coveredBond w =>
    -- Ziff. 8.2–8.8: from the weight of the issuing institution.
    if w ≤ pct 20 then some 10 else if w ≤ pct 30 then some 15 else if w ≤ pct 40 then some 20
    else if w ≤ pct 50 then some 25 else if w ≤ pct 75 then some 35
    else if w ≤ pct 100 then some 50 else some 100

/-- The risk weight of a cell of Anhang 2, in basis points. `none` where the
table has «–». -/
def weight (c : PositionClass) (r : Rating) (g : Grade := .a) : Option BasisPoints :=
  let col : Rating → Option Nat := fun
    | .r1 => (rated c).bind (·[0]?) | .r2 => (rated c).bind (·[1]?)
    | .r3 => (rated c).bind (·[2]?) | .r4 => (rated c).bind (·[3]?)
    | .r5 => (rated c).bind (·[4]?) | .r6 => (rated c).bind (·[5]?)
    | .r7 => (rated c).bind (·[6]?) | .unrated => unratedPct c g
  (col r).map pct

/-- Worse ratings never weigh less: along each row the rated columns rise. -/
theorem rated_rows_monotone :
    [PositionClass.sovereign, .publicBody, .mdb, .bankShort, .bankLong, .jointInstitution,
      .corporate, .sme, .objectFinance, .commodityFinance, .coveredBond 0].all
      (fun c => match rated c with
        | some l => (l.zip l.tail).all (fun (a, b) => a ≤ b)
        | none => false) = true := by decide

/-- Every rated row has the seven columns. -/
theorem rated_rows_complete :
    [PositionClass.sovereign, .publicBody, .mdb, .bankShort, .bankLong, .jointInstitution,
      .corporate, .sme, .objectFinance, .commodityFinance, .coveredBond 0].all
      (fun c => (rated c).map List.length == some 7) = true := by decide

example : weight .sovereign .r3 = some (pct 20) := by decide
example : weight .corporate .unrated = some (pct 100) := by decide
example : weight .bankLong .unrated .b = some (pct 75) := by decide
example : weight .unratedCanton .r1 = none := by decide
example : weight (.coveredBond (pct 50)) .unrated = some (pct 25) := by decide

/-! ## Choosing the weight -/

/-- **Art. 64 Abs. 6 ERV.** «Bei zwei oder mehr Ratings mit unterschiedlichen
zugeordneten Risikogewichten sind die Ratings, die den beiden niedrigsten
Risikogewichten entsprechen, auszuwählen und das höhere dieser beiden
Risikogewichte anzuwenden.» Given the weights of all available ratings; with
none, `none` (then Abs. 5: «ohne Rating»). -/
def fromSeveral (ws : List BasisPoints) : Option BasisPoints :=
  match ws.min? with
  | none => none
  | some m =>
    -- the second lowest: the lowest once one lowest is removed
    match (ws.erase m).min? with
    | none => some m
    | some m2 => some m2

/-- The weight applied is the weight of one of the ratings. -/
theorem fromSeveral_mem (ws : List BasisPoints) (w : BasisPoints)
    (h : fromSeveral ws = some w) : w ∈ ws := by
  unfold fromSeveral at h
  split at h
  · simp at h
  · rename_i m hm
    split at h
    · simp at h; subst h; exact List.min?_mem hm
    · rename_i m2 hm2
      simp at h; subst h
      exact List.mem_of_mem_erase (List.min?_mem hm2)

/-- Two lowest are 20 and 50: 50 applies. Equal lowest weights: that weight. -/
example : fromSeveral [pct 50, pct 20, pct 100] = some (pct 50) := by decide
example : fromSeveral [pct 20, pct 20, pct 100] = some (pct 20) := by decide

/-- **Art. 64a Abs. 2 ERV.** The weights of the four classes of short-term
ratings: «a. Klasse 1: 20 Prozent; b. Klasse 2: 50 Prozent; c. Klasse 3: 100
Prozent; d. Klasse 4: 150 Prozent.» -/
def shortTerm : Fin 4 → BasisPoints
  | 0 => pct 20 | 1 => pct 50 | 2 => pct 100 | 3 => pct 150

/-- **Art. 64a Abs. 5 ERV.** The floor for an unrated position towards a bank or
an enterprise whose short-term rating elsewhere gives 50 % (short-term
positions: 100 %) or 150 % (all positions: 150 %, unless mitigated under
Art. 61, Abs. 6). -/
def unratedFloor (shortTermWeightElsewhere : BasisPoints) (shortPosition mitigated : Bool) :
    BasisPoints :=
  if shortTermWeightElsewhere = pct 150 && !mitigated then pct 150
  else if shortTermWeightElsewhere = pct 50 && shortPosition then pct 100
  else 0

/-- **Art. 69 Abs. 1 ERV.** A bank of sub-class A holding CET1 of at least 14 %
of its risk-weighted positions and 5 % of its total exposure: positions of
Ziff. 4.2 towards it weigh 30 % instead of 40 %. -/
def bankLongUnratedA (cet1Rwa cet1Leverage : BasisPoints) : BasisPoints :=
  if pct 14 ≤ cet1Rwa && pct 5 ≤ cet1Leverage then pct 30 else pct 40

/-- **Art. 70 Abs. 3–4 ERV.** An enterprise is an SME with a consolidated
turnover «von höchstens 75 Millionen Franken»; a bank of category 3 to 5 may
also treat an enterprise of at most 250 employees as one. -/
def isSme (turnover : CHF) (employees : Nat) (bankCategory : Category) : Bool :=
  decide (turnover ≤ 75000000) ||
    (decide (employees ≤ 250) && match bankCategory with | .c3 | .c4 | .c5 => true | _ => false)

/-- **Art. 70 Abs. 4 ERV**, last sentence: an unrated enterprise that is an SME
only by its staff weighs 90 %. The weight of an unrated corporate position. -/
def unratedCorporate (turnover : CHF) (employees : Nat) (bankCategory : Category) : BasisPoints :=
  if turnover ≤ 75000000 then pct 85
  else if isSme turnover employees bankCategory then pct 90
  else pct 100

example : unratedCorporate 80000000 200 .c4 = pct 90 := by decide
example : unratedCorporate 80000000 200 .c2 = pct 100 := by decide
example : unratedCorporate 60000000 900 .c1 = pct 85 := by decide

/-- Every provision cited in this module is in force. -/
theorem riskWeights_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("64", "2"), ("64", "5"), ("64", "6"), ("64a", "2"), ("64a", "5"), ("64a", "6"),
       ("68a", "1"), ("69", "1"), ("69", "4"), ("70", "3"), ("70", "4")] = true := by
  decide +kernel

end SwissLaw.ERV.RiskWeights
