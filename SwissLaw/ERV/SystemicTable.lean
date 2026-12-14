import SwissLaw.ERV.Systemic
import SwissLaw.Gen.ERV
import SwissLaw.Gen.Upcoming2027.ERV

/-!
# Anhang 9 ERV — the surcharges of systemically important banks

ROADMAP 19. `SwissLaw.ERV.Systemic` takes the bucket table of Anhang 9 as a
parameter. This module supplies the published tables: the one in force, and the
one in force from 1 January 2027, which moves the buckets for the
Gesamtengagement up.

Both tables have the same shape. Market share: M1 below 12 %, then a step of
0.125 % (leverage ratio) and 0.36 % (RWA ratio) at 12, 17 and 22 %, and «Je
weitere 5 Prozentpunkte Marktanteil» from 27 %. Gesamtengagement: G1 below the
first value, steps at the next three, and then «Je weitere 215 Milliarden
Franken» (in force) or «Je weitere 255 Milliarden Franken» (2027).

Reading adopted [ERV Anhang 9]: the rows «Bei einem Marktanteil von 27 Prozent und mehr» and
«Bei einem Gesamtengagement von über …» begin a fifth bucket at their lower
end, with one more step; each further 5 percentage points, or 215 or 255
billion, adds a step. The tables are generated up to 100 % market share and to
twenty steps above the last bucket, beyond any bank's size.
-/

namespace SwissLaw.ERV.Systemic.Table

open SwissLaw.ERV.Systemic

/-- One step: «0,125 %» on the leverage ratio and «0,36 %» on the RWA ratio, in
parts per million. -/
def step (threshold : Nat) : BucketRow := ⟨threshold, 1250, 3600⟩

/-- **Anhang 9 Ziff. 1.** Thresholds in basis points of market share: M2 from
12 %, M3 from 17 %, M4 from 22 %, then from 27 % every 5 points. Equal in both
versions. -/
def marketShareRows : List BucketRow :=
  [step 1200, step 1700, step 2200] ++ (List.range 15).map fun k => step (2700 + 500 * k)

def bn : Nat := 1000000000

/-- **Anhang 9 Ziff. 2, in force.** «G1 | < 697 Mrd. CHF», «G2 | < 912 Mrd.
CHF», «G3 | < 1127 Mrd. CHF», «G4 | < 1341 Mrd. CHF»; then «Bei einem
Gesamtengagement von über 1341 Milliarden Franken» each further 215 billion. -/
def sizeRows2025 : List BucketRow :=
  [step (697 * bn), step (912 * bn), step (1127 * bn)]
    ++ (List.range 20).map fun k => step (1341 * bn + 1 + 215 * bn * k)

/-- **Anhang 9 Ziff. 2, from 2027.** «G1 | < 826 Mrd. CHF» … «G4 | ≤ 1591
Mrd. CHF»; then «Bei einem Gesamtengagement von über 1591 Milliarden Franken»
each further 255 billion. -/
def sizeRows2027 : List BucketRow :=
  [step (826 * bn), step (1081 * bn), step (1336 * bn)]
    ++ (List.range 20).map fun k => step (1591 * bn + 1 + 255 * bn * k)

def annex2025 : Annex9 := ⟨marketShareRows, sizeRows2025⟩
def annex2027 : Annex9 := ⟨marketShareRows, sizeRows2027⟩

def profile (credit deposit : BasisPoints) (exposure : CHF) : Profile :=
  { creditShare := credit, depositShare := deposit, leverageExposure := exposure }

/-- A bank with a market share of 15 % (M2) and a Gesamtengagement of 900
billion: G2 in both versions (697 ≤ 900 < 912; 826 ≤ 900 < 1081). Total: 4.75 %
and 13.58 %. -/
example : totalRequirement annex2025 (profile 1500 1000 (900 * bn)) = ⟨47500, 135800⟩ := by decide
example : totalRequirement annex2027 (profile 1500 1000 (900 * bn)) = ⟨47500, 135800⟩ := by decide

/-- At 1200 billion the 2027 table is one step lighter: G4 in force (1127 ≤ 1200 <
1341), G3 from 2027 (1081 ≤ 1200 < 1336). -/
example : sizeSurcharge annex2025 (profile 0 0 (1200 * bn)) = ⟨3750, 10800⟩ := by decide
example : sizeSurcharge annex2027 (profile 0 0 (1200 * bn)) = ⟨2500, 7200⟩ := by decide

/-- Rows with the same increments whose thresholds are each at least as high
never give a larger surcharge. -/
theorem stepSum_le_of_later (f : BucketRow → Nat) (xs ys : List BucketRow)
    (hl : xs.length = ys.length)
    (h : ∀ p ∈ xs.zip ys, f p.1 = f p.2 ∧ p.1.threshold ≤ p.2.threshold) (x : Nat) :
    stepSum f ys x ≤ stepSum f xs x := by
  induction xs generalizing ys with
  | nil => cases ys with
    | nil => exact Nat.le_refl _
    | cons _ _ => simp at hl
  | cons a xs ih => cases ys with
    | nil => simp at hl
    | cons b ys =>
      have hab := h (a, b) (by simp)
      have ih' := ih ys (by simpa using hl) (fun p hp => h p (by simp [hp]))
      simp only [stepSum]
      have e : f a = f b := hab.1
      have t : a.threshold ≤ b.threshold := hab.2
      by_cases hb : b.threshold ≤ x
      · have ha : a.threshold ≤ x := Nat.le_trans t hb
        simp only [ha, hb, ite_true, e]; omega
      · by_cases ha : a.threshold ≤ x <;> simp only [ha, hb, ite_true, ite_false] <;> omega

/-- Every row of the 2027 size table lies at or above the row of the table in
force, with the same step. -/
theorem rows_later :
    sizeRows2025.length = sizeRows2027.length ∧
    (sizeRows2025.zip sizeRows2027).all
      (fun p => p.1.lr == p.2.lr && p.1.rwa == p.2.rwa && decide (p.1.threshold ≤ p.2.threshold))
      = true := by decide +kernel

/-- **From 2027 the size surcharge is never higher**, for any Gesamtengagement. -/
theorem size2027_le_2025 (x : Nat) :
    stepSum (·.lr) sizeRows2027 x ≤ stepSum (·.lr) sizeRows2025 x ∧
    stepSum (·.rwa) sizeRows2027 x ≤ stepSum (·.rwa) sizeRows2025 x := by
  have ⟨hl, hall⟩ := rows_later
  have h := List.all_eq_true.mp hall
  constructor
  · apply stepSum_le_of_later _ _ _ hl
    intro p hp
    have := h p hp
    simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at this
    exact ⟨this.1.1, this.2⟩
  · apply stepSum_le_of_later _ _ _ hl
    intro p hp
    have := h p hp
    simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at this
    exact ⟨this.1.2, this.2⟩

/-- The conditions of Anhang 9 Ziff. 2 in force, as written: G1 to G4 by
their upper bounds («< 697», «< 912», «< 1127», «< 1341 Mrd. CHF»), and Ziff.
2.2 «über 1341 Milliarden Franken». -/
def coveredBy2025 (x : Nat) : Bool :=
  x < 697 * bn || x < 912 * bn || x < 1127 * bn || x < 1341 * bn || x > 1341 * bn

/-- The same for 2027: «< 826», «< 1081», «< 1336», «≤ 1591 Mrd. CHF», and
«über 1591 Milliarden Franken». -/
def coveredBy2027 (x : Nat) : Bool :=
  x < 826 * bn || x < 1081 * bn || x < 1336 * bn || x ≤ 1591 * bn || x > 1591 * bn

/-- **The gap of the table in force.** A Gesamtengagement of exactly 1341
billion meets none of the bucket conditions: it is not «< 1341 Mrd. CHF» (G4),
and not «über 1341 Milliarden Franken» (Ziff. 2.2). It does fall under the
heading of Ziff. 2.1, «Bei einem Gesamtengagement von bis zu 1341 Milliarden
Franken» (in French "égal ou inférieur", in Italian "pari o inferiore"), whose table
has no row for it. The three languages agree.

Reading adopted [ERV Anhang 9 Ziff. 2.1]: the heading of Ziff. 2.1 decides, and the amount is in its
highest bucket, G4 (`sizeRows2025`). -/
theorem gap_at_1341 : coveredBy2025 (1341 * bn) = false := by decide

/-- It is the only gap. -/
theorem gap_only_1341 (x : Nat) (h : x ≠ 1341 * bn) : coveredBy2025 x = true := by
  unfold coveredBy2025 bn at *; simp only [Bool.or_eq_true, decide_eq_true_eq]; omega

/-- **The 2027 version closes it** («≤ 1591»): every Gesamtengagement falls under
some row. -/
theorem no_gap_2027 (x : Nat) : coveredBy2027 x = true := by
  unfold coveredBy2027 bn; simp only [Bool.or_eq_true, decide_eq_true_eq]; omega

/-- Every provision cited in this module is in force, in both versions. -/
theorem table_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce [("129", "2"), ("129", "3"), ("129", "4")] = true ∧
    SwissLaw.Gen.Upcoming2027.ERV.act.allInForce [("129", "2"), ("129", "3"), ("129", "4")] = true := by
  constructor <;> decide +kernel

end SwissLaw.ERV.Systemic.Table
