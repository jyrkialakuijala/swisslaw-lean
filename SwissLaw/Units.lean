import SwissLaw.Money
import SwissLaw.Bank

/-!
# Francs, basis points and counts as distinct types

ROADMAP 66. Inside the modules an amount, a rate and a count are all `Nat`
(`CHF` and `BasisPoints` are notations): that is what lets `decide` and
`omega` prove the rules. The price is that nothing stops a rate being added to
an amount.

This module puts distinct types at the boundary, where figures come in:
`Francs`, `Bps` and `Count` are structures around a `Nat`, with only the
operations that make sense between them. Francs add to francs; a rate applies
to francs and gives francs; a count multiplies francs. A rate plus an amount
does not elaborate (the `#check_failure` lines below). Each typed operation is
proved to be the `Nat` operation of `SwissLaw.Money`, so a rule proved on
`Nat` holds of the typed figures, and `Bank.ofTyped` builds the shared bank
record from typed figures.
-/

namespace SwissLaw.Units

open SwissLaw

/-- An amount in whole francs. -/
structure Francs where
  val : Nat
  deriving DecidableEq, Repr, Ord

/-- A rate in basis points (`10000` = 100 %). -/
structure Bps where
  val : Nat
  deriving DecidableEq, Repr, Ord

/-- A number of things: clients, properties, days. -/
structure Count where
  val : Nat
  deriving DecidableEq, Repr, Ord

instance : Add Francs := ⟨fun a b => ⟨a.val + b.val⟩⟩
instance : Sub Francs := ⟨fun a b => ⟨a.val - b.val⟩⟩
instance : LE Francs := ⟨fun a b => a.val ≤ b.val⟩
instance : LT Francs := ⟨fun a b => a.val < b.val⟩
instance (a b : Francs) : Decidable (a ≤ b) := inferInstanceAs (Decidable (a.val ≤ b.val))
instance (a b : Francs) : Decidable (a < b) := inferInstanceAs (Decidable (a.val < b.val))
instance : OfNat Francs n := ⟨⟨n⟩⟩

instance : Add Bps := ⟨fun a b => ⟨a.val + b.val⟩⟩
instance : LE Bps := ⟨fun a b => a.val ≤ b.val⟩
instance (a b : Bps) : Decidable (a ≤ b) := inferInstanceAs (Decidable (a.val ≤ b.val))

instance : Add Count := ⟨fun a b => ⟨a.val + b.val⟩⟩
instance : LE Count := ⟨fun a b => a.val ≤ b.val⟩
instance (a b : Count) : Decidable (a ≤ b) := inferInstanceAs (Decidable (a.val ≤ b.val))

/-- `p` percent. -/
def Bps.percent (p : Nat) : Bps := ⟨pct p⟩

/-- A count of items each worth an amount. -/
instance : HMul Count Francs Francs := ⟨fun n a => ⟨n.val * a.val⟩⟩

/-- `r` of `x`, rounded up to the franc (`rateOfCeil`). -/
def Bps.of (r : Bps) (x : Francs) : Francs := ⟨rateOfCeil r.val x.val⟩

/-- The typed rate tests: `part` is at least / at most / more than `r` of
`whole`. -/
def atLeast (part whole : Francs) (r : Bps) : Bool := decide (atLeastRate part.val whole.val r.val)
def atMost (part whole : Francs) (r : Bps) : Bool := decide (atMostRate part.val whole.val r.val)
def exceeds (part whole : Francs) (r : Bps) : Bool := decide (exceedsRate part.val whole.val r.val)

/-! ## The typed operations are the `Nat` ones -/

theorem add_val (a b : Francs) : (a + b).val = a.val + b.val := rfl
theorem sub_val (a b : Francs) : (a - b).val = a.val - b.val := rfl
theorem le_iff (a b : Francs) : a ≤ b ↔ a.val ≤ b.val := Iff.rfl
theorem mul_val (n : Count) (a : Francs) : (n * a).val = n.val * a.val := rfl

theorem atLeast_iff (p w : Francs) (r : Bps) : atLeast p w r = true ↔ atLeastRate p.val w.val r.val := by
  simp [atLeast]

/-- `Bps.of` is the requirement as an amount: a part meets the rate exactly
when it reaches `r.of whole` (from `atLeastRate_iff_rateOfCeil_le`). -/
theorem atLeast_iff_of (p w : Francs) (r : Bps) : atLeast p w r = true ↔ r.of w ≤ p := by
  rw [atLeast_iff, atLeastRate_iff_rateOfCeil_le]; exact Iff.rfl

/-- A higher rate is harder to meet, in the typed form. -/
theorem atLeast_anti {p w : Francs} {r s : Bps} (h : r ≤ s) (hs : atLeast p w s = true) :
    atLeast p w r = true := by
  rw [atLeast_iff] at *; exact atLeastRate_anti h hs

/-! ## What does not elaborate -/

-- A rate added to an amount.
#check_failure ((Bps.percent 8) + (100 : Francs))
-- A count added to an amount.
#check_failure ((⟨3⟩ : Count) + (100 : Francs))
-- Amounts compared with rates.
#check_failure ((100 : Francs) ≤ Bps.percent 8)
-- A rate tested against a rate as if it were an amount.
#check_failure (atLeast (Bps.percent 8) (100 : Francs) (Bps.percent 8))

#guard (Bps.percent 8).of 1001 == ⟨81⟩
#guard atLeast 45 1000 ⟨450⟩
#guard !atLeast 44 1000 ⟨450⟩

/-! ## Typed input to the bank record -/

/-- The capital and exposure figures of a bank, typed. -/
structure TypedFigures where
  totalAssets : Francs
  assetsUnderManagement : Francs
  privilegedDeposits : Francs
  minimumCapital : Francs
  cet1 : Francs
  at1 : Francs
  t2 : Francs
  rwa : Francs
  leverageExposure : Francs
  ccyb : Bps
  deriving Repr

/-- The shared bank record from typed figures; the liquidity parts are given as
they are. -/
def ofTyped (t : TypedFigures) (hqla : LiqV.HqlaStock) (flows : LiqV.Flows)
    (funding : LiqV.StableFunding) : Bank.Bank where
  figures := ⟨t.totalAssets.val, t.assetsUnderManagement.val, t.privilegedDeposits.val,
    t.minimumCapital.val⟩
  systemic := false
  capital := ⟨t.cet1.val, t.at1.val, t.t2.val⟩
  exposure := ⟨t.rwa.val, t.leverageExposure.val⟩
  ccyb := t.ccyb.val
  hqla := hqla
  flows := flows
  funding := funding

/-- **Art. 42 Abs. 1 Bst. b ERV** in the typed form: total capital of at least
8 % of the risk-weighted positions, stated with `Bps` and `Francs`. -/
theorem minimum_total_typed (t : TypedFigures) :
    atLeast (t.cet1 + t.at1 + t.t2) t.rwa (Bps.percent 8) = true ↔
      atLeastRate (ofTyped t ⟨0, 0, 0⟩ ⟨0, 0⟩ ⟨0, 0⟩).capital.total
        (ofTyped t ⟨0, 0, 0⟩ ⟨0, 0⟩ ⟨0, 0⟩).exposure.rwa 800 := by
  rw [atLeast_iff]; rfl

end SwissLaw.Units
