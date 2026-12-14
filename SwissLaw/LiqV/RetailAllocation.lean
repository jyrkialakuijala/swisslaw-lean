import SwissLaw.Money
import SwissLaw.LiqV.StableDeposits
import SwissLaw.LiqV.Outflows
import SwissLaw.Gen.Upcoming2027.LiqV_FINMA

/-!
# The deposit-insurance cap allocated across clients — LiqV-FINMA Art. 46, 50

ROADMAP 36. `SwissLaw.LiqV.Lcr.retailLines` forms the outflow lines of one
client and takes, as an input, whether the cap of Art. 46 Abs. 2 LiqV-FINMA
still has room for the client's stable part. This module computes that across
the whole retail book: the stable candidates are covered in the order of Art.
46 Abs. 3 Bst. a (term deposits of more than 30 days first, then the others),
and the lines are formed from what is covered.

Reading adopted [LiqV-FINMA Art. 46 Abs. 3 Bst. a]: within each of the two buckets the text sets no order between
clients; the clients are taken in the order given. The wholesale bucket of Abs.
3 Bst. b is not part of the retail lines.
-/

namespace SwissLaw.LiqV.RetailAllocation

open SwissLaw.LiqV.Lcr

/-- A retail deposit of one client. -/
structure Client where
  deposit : CHF
  /-- `StableDeposits.Deposit.stable` of the deposit. -/
  stable : Bool
  /-- A vested-benefits or tied pillar 3a deposit (Anhang 2 Ziff. 1.1 LiqV:
  «unabhängig von ihrer Höhe»). -/
  pillar : Bool := false
  /-- **Art. 46 Abs. 3 Bst. a Ziff. 1.** A term of more than 30 calendar days. -/
  longTerm : Bool := false
  deriving Repr, DecidableEq

/-- Whether the deposit is split under Art. 50 (more than 1,5 million francs and
not pillar money). -/
def Client.splits (k : Client) : Bool := !k.pillar && decide (1500000 < k.deposit)

/-- **Art. 50 Bst. c.** The large-volume part. -/
def Client.large (k : Client) : CHF := if k.splits then k.deposit - 1500000 else 0

/-- The part that is stable if the cap has room: the whole deposit, or under
Art. 50 Bst. a «Einlagen bis 100 000 Franken». -/
def Client.candidate (k : Client) : CHF :=
  if !k.stable then 0 else if k.splits then min k.deposit 100000 else k.deposit

theorem candidate_large_le (k : Client) : k.candidate + k.large ≤ k.deposit := by
  unfold Client.candidate Client.large
  cases k.stable <;> cases h : k.splits <;> simp [Client.splits] at * <;> omega

/-- The lines of one client once `cov` of its candidate is covered. A term deposit of more
than 30 days takes its share of the cap (Art. 46 Abs. 3 Bst. a Ziff. 1) but is no outflow of
the 30 days: Anhang 2 Ziff. 1.1 LiqV, «Termineinlagen mit einer Restlaufzeit von mehr als 30
Kalendertagen sind nicht zu berücksichtigen» (found by the independent review of
data/verify/modules/). -/
def Client.lines (k : Client) (cov : CHF) : List (Outflow × CHF) :=
  if k.longTerm then []
  else [(.retailStable, cov), (.retailLessStable, k.deposit - k.large - cov), (.retailLarge, k.large)]

/-- Cover the candidates in order, as far as the cap reaches. -/
def go : CHF → List Client → List (Outflow × CHF)
  | _, [] => []
  | c, k :: ks => k.lines (min c k.candidate) ++ go (c - min c k.candidate) ks

/-- **Art. 46 Abs. 3 Bst. a, Art. 50 LiqV-FINMA.** The retail lines of the whole
book under cap `cap`: long-term deposits first, then the others. -/
def lines (cap : CHF) (ks : List Client) : List (Outflow × CHF) :=
  go cap (ks.filter (·.longTerm) ++ ks.filter (!·.longTerm))

/-! ## Properties -/

def sumAmt : List (Outflow × CHF) → CHF
  | [] => 0
  | x :: xs => x.2 + sumAmt xs

def stableAmt : List (Outflow × CHF) → CHF
  | [] => 0
  | x :: xs => (if x.1 = .retailStable then x.2 else 0) + stableAmt xs

theorem sumAmt_append (a b : List (Outflow × CHF)) : sumAmt (a ++ b) = sumAmt a + sumAmt b := by
  induction a with
  | nil => simp [sumAmt]
  | cons x xs ih => simp [sumAmt, ih]; omega

theorem stableAmt_append (a b : List (Outflow × CHF)) :
    stableAmt (a ++ b) = stableAmt a + stableAmt b := by
  induction a with
  | nil => simp [stableAmt]
  | cons x xs ih => simp [stableAmt, ih]; omega

/-- The deposits that are outflows of the 30 days: those of a term up to 30 days. -/
def deposits : List Client → CHF
  | [] => 0
  | k :: ks => (if k.longTerm then 0 else k.deposit) + deposits ks

def candidates : List Client → CHF
  | [] => 0
  | k :: ks => k.candidate + candidates ks

/-- The candidates that become lines (a term up to 30 days). -/
def shortCandidates : List Client → CHF
  | [] => 0
  | k :: ks => (if k.longTerm then 0 else k.candidate) + shortCandidates ks

/-- **Nothing is lost**: the lines add up to the deposits of a term up to 30 days. -/
theorem lines_long (k : Client) (cov : CHF) (h : k.longTerm = true) : k.lines cov = [] := by
  simp [Client.lines, h]

theorem lines_short (k : Client) (cov : CHF) (h : k.longTerm = false) :
    k.lines cov = [(.retailStable, cov), (.retailLessStable, k.deposit - k.large - cov),
      (.retailLarge, k.large)] := by
  simp [Client.lines, h]

theorem go_total (c : CHF) (ks : List Client) : sumAmt (go c ks) = deposits ks := by
  induction ks generalizing c with
  | nil => rfl
  | cons k ks ih =>
    have := candidate_large_le k
    have : min c k.candidate ≤ k.candidate := Nat.min_le_right _ _
    cases hl : k.longTerm
    · rw [go, sumAmt_append, ih, lines_short k _ hl]
      simp only [sumAmt, deposits, hl]
      simp
      omega
    · rw [go, sumAmt_append, ih, lines_long k _ hl]
      simp [sumAmt, deposits, hl]

/-- **The cap holds**: no more is stable than the cap. -/
theorem go_stable_le (c : CHF) (ks : List Client) : stableAmt (go c ks) ≤ c := by
  induction ks generalizing c with
  | nil => exact Nat.zero_le _
  | cons k ks ih =>
    have := ih (c - min c k.candidate)
    have : min c k.candidate ≤ c := Nat.min_le_left _ _
    cases hl : k.longTerm
    · rw [go, stableAmt_append, lines_short k _ hl]
      simp [stableAmt]
      omega
    · rw [go, stableAmt_append, lines_long k _ hl]
      simp [stableAmt]
      omega

/-- **Below the cap everything stable stays stable**: the stable lines are the candidates
of a term up to 30 days; the longer terms took their share of the cap without a line. -/
theorem go_full (c : CHF) (ks : List Client) (h : candidates ks ≤ c) :
    stableAmt (go c ks) = shortCandidates ks := by
  induction ks generalizing c with
  | nil => rfl
  | cons k ks ih =>
    simp only [candidates] at h
    have e : min c k.candidate = k.candidate := Nat.min_eq_right (by omega)
    cases hl : k.longTerm
    · rw [go, e, stableAmt_append, lines_short k _ hl, ih (c - k.candidate) (by omega)]
      simp [stableAmt, shortCandidates, hl]
    · rw [go, e, stableAmt_append, lines_long k _ hl, ih (c - k.candidate) (by omega)]
      simp [stableAmt, shortCandidates, hl]

/-- **Agreement with `retailLines`.** With room in the cap, a client's lines are
those of `Lcr.retailLines` with `withinCap` true, up to zero amounts. -/
example : lines 10000000 [⟨2000000, true, false, false⟩] =
    [(.retailStable, 100000), (.retailLessStable, 1400000), (.retailLarge, 500000)] ∧
    retailLines true true false 2000000 =
    [(.retailStable, 100000), (.retailLessStable, 1400000), (.retailLarge, 500000)] := by decide

/-- **The order binds.** A cap of 150 000 for two stable clients of 100 000:
the long-term deposit takes 100 000 of the cap first, even though it comes second in the
list, so the short-term one is stable for 50 000 only. The long-term deposit itself is
no outflow of the 30 days (Anhang 2 Ziff. 1.1 LiqV) and has no line. -/
example : lines 150000 [⟨100000, true, false, false⟩, ⟨100000, true, false, true⟩] =
    [(.retailStable, 50000), (.retailLessStable, 50000), (.retailLarge, 0)] := by decide

/-- Of two stable clients of 100 000, one with a term of more than 30 days, only the
other's 100 000 can become a stable line. -/
example : shortCandidates [⟨100000, true, false, false⟩, ⟨100000, true, false, true⟩] = 100000 := by
  decide

/-- Every provision cited in this module is in force from 2027. -/
theorem allocation_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.LiqV_FINMA.act.allInForce [("46", "2"), ("46", "3"), ("50", "")]
      = true := by
  decide +kernel

end SwissLaw.LiqV.RetailAllocation
