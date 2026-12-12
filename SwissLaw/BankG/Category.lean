import SwissLaw.Money
import SwissLaw.Gen.BankV
import SwissLaw.ERV.Capital

/-!
# Aufsichtskategorie — Art. 2 Abs. 2–3 BankV, Anhang 3

The supervisory category of a bank computed from its four figures (ROADMAP 11),
so that modules taking an `ERV.Category` as input can derive it instead.

Reading adopted [BankV Art. 2 Abs. 3; BankV Anhang 3]: Art. 2 Abs. 3 says a bank is placed in the highest category
«in der sie mindestens drei Schwellenwerte erreicht», while the table of
Anhang 3 writes each threshold as «> 280» and so on. At exactly a threshold the
two words differ; the table is followed, so a threshold is reached only when it
is exceeded. The FINMA's power to depart from the thresholds in individual
cases (Art. 2 Abs. 4) is not modelled.
-/

namespace SwissLaw.BankG.Category

open SwissLaw.ERV (Category)

/-- The four criteria of **Art. 2 Abs. 2 BankV**, in francs: «a. Bilanzsumme;
b. verwaltete Vermögen; c. privilegierte Einlagen; d. Mindesteigenmittel.» -/
structure Figures where
  totalAssets : CHF
  assetsUnderManagement : CHF
  privilegedDeposits : CHF
  minimumCapital : CHF
  deriving DecidableEq, Repr

/-- The thresholds of a category, in millions of francs, in the order of the
criteria. -/
structure Thresholds where
  totalAssets : Nat
  assetsUnderManagement : Nat
  privilegedDeposits : Nat
  minimumCapital : Nat
  deriving DecidableEq, Repr

/-- **Anhang 3 BankV**, «Kriterien sowie Schwellenwerte in Mrd. CHF», for
categories 1 to 4 (category 5 is the rest). In millions. -/
def thresholds : Nat → Thresholds
  | 1 => ⟨280000, 1625000, 32000, 20000⟩
  | 2 => ⟨115000, 815000, 21500, 2000⟩
  | 3 => ⟨17000, 32500, 530, 250⟩
  | _ => ⟨1125, 3250, 105, 50⟩

/-- `1` if `x` francs exceed `t` million. -/
def over (t : Nat) (x : CHF) : Nat := if t * 1000000 < x then 1 else 0

/-- How many thresholds of category `k` the bank reaches. -/
def reached (k : Nat) (f : Figures) : Nat :=
  over (thresholds k).totalAssets f.totalAssets +
    over (thresholds k).assetsUnderManagement f.assetsUnderManagement +
    over (thresholds k).privilegedDeposits f.privilegedDeposits +
    over (thresholds k).minimumCapital f.minimumCapital

/-- **Art. 2 Abs. 3 BankV.** «Eine Bank wird ausgehend von der Kategorie 5 in die
höchste Kategorie nach Anhang 3 eingeteilt, in der sie mindestens drei
Schwellenwerte erreicht.» As a number, 1 to 5. -/
def rank (f : Figures) : Nat :=
  if 3 ≤ reached 1 f then 1
  else if 3 ≤ reached 2 f then 2
  else if 3 ≤ reached 3 f then 3
  else if 3 ≤ reached 4 f then 4
  else 5

/-- The category, as the `ERV.Category` the other modules use. -/
def category (f : Figures) : Category :=
  match rank f with
  | 1 => .c1 | 2 => .c2 | 3 => .c3 | 4 => .c4 | _ => .c5

/-- Figures that are larger, criterion by criterion. -/
def Figures.le (f g : Figures) : Prop :=
  f.totalAssets ≤ g.totalAssets ∧ f.assetsUnderManagement ≤ g.assetsUnderManagement ∧
    f.privilegedDeposits ≤ g.privilegedDeposits ∧ f.minimumCapital ≤ g.minimumCapital

theorem over_mono (t : Nat) {x y : CHF} (h : x ≤ y) : over t x ≤ over t y := by
  unfold over; split <;> split <;> omega

theorem reached_mono (k : Nat) {f g : Figures} (h : f.le g) : reached k f ≤ reached k g := by
  obtain ⟨h1, h2, h3, h4⟩ := h
  unfold reached
  have := over_mono (thresholds k).totalAssets h1
  have := over_mono (thresholds k).assetsUnderManagement h2
  have := over_mono (thresholds k).privilegedDeposits h3
  have := over_mono (thresholds k).minimumCapital h4
  omega

/-- A bank that grows on every criterion never moves to a lower category (a
larger category number). -/
theorem rank_mono {f g : Figures} (h : f.le g) : rank g ≤ rank f := by
  have r1 := reached_mono 1 h
  have r2 := reached_mono 2 h
  have r3 := reached_mono 3 h
  have r4 := reached_mono 4 h
  unfold rank
  split <;> split <;> (try split) <;> (try split) <;> (try split) <;> (try split) <;>
    (try split) <;> (try split) <;> omega

theorem rank_le_five (f : Figures) : rank f ≤ 5 := by
  unfold rank; split <;> (try split) <;> (try split) <;> (try split) <;> omega

/-- Two criteria are not enough: a bank above the category-1 thresholds for
total assets and assets under management, but small on the other two, is in
category 4, and in category 3 once a third threshold of that category is
reached. -/
example : rank ⟨300000000000, 2000000000000, 400000000, 200000000⟩ = 4 := by decide
example : rank ⟨300000000000, 2000000000000, 600000000, 200000000⟩ = 3 := by decide
/-- At exactly CHF 1.125 billion of total assets the threshold is not exceeded. -/
example : over 1125 1125000000 = 0 := by decide
/-- A small bank. -/
example : category ⟨900000000, 2000000000, 80000000, 40000000⟩ = .c5 := by decide

/-- Every provision cited in this module is in force. -/
theorem category_provisions_in_force :
    SwissLaw.Gen.BankV.act.allInForce [("2", "2"), ("2", "3"), ("2", "4")] = true := by
  decide +kernel

end SwissLaw.BankG.Category
