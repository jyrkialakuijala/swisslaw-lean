import SwissLaw.ERV.LargeExposurePositions
import SwissLaw.Gen.Upcoming2027.RVV_FINMA

/-!
# Nth-to-default baskets — RVV-FINMA Art. 14

ROADMAP 24. Credit default swaps on several reference entities, from 2027.

* Bst. a (protection bought): the positions towards the reference entities are
  not reduced, and a credit equivalent of at most the outstanding premiums is
  added.
* Bst. b (protection sold): «Die N-1 risikogewichtet kleinsten im Basket
  enthaltenen Positionen müssen nicht in der jeweiligen Gesamtposition gegenüber
  den zugehörigen Emittentinnen oder Emittenten berücksichtigt werden; beim
  Ausfall einer der im Basket enthaltenen Positionen reduziert sich N jeweils um
  eins.»
-/

namespace SwissLaw.ERV.Positions.NthToDefault

/-- A name in the basket: its issuer, its risk-weighted amount (which orders the
names) and the position it gives. -/
structure Name where
  issuer : String
  weighted : Nat
  position : CHF
  deriving Repr, DecidableEq

/-- Insertion by risk-weighted amount, so that the computation stays within
what the kernel can evaluate. Ties keep the basket's order. -/
def insert (x : Name) : List Name → List Name
  | [] => [x]
  | y :: ys => if x.weighted < y.weighted then x :: y :: ys else y :: insert x ys

def sortByWeight : List Name → List Name
  | [] => []
  | x :: xs => insert x (sortByWeight xs)

theorem length_insert (x : Name) (l : List Name) : (insert x l).length = l.length + 1 := by
  induction l with
  | nil => rfl
  | cons y ys ih => simp only [insert]; split <;> simp [ih]

theorem length_sort (l : List Name) : (sortByWeight l).length = l.length := by
  induction l with
  | nil => rfl
  | cons x xs ih => simp [sortByWeight, length_insert, ih]

/-- **Art. 14 Bst. b, second half.** «beim Ausfall einer der im Basket enthaltenen
Positionen reduziert sich N jeweils um eins.» `n` as written in the contract,
`defaulted` the names already in default (and no longer in `names`). -/
def currentN (n defaulted : Nat) : Nat := n - defaulted

/-- **Art. 14 Bst. b.** The names that count for the seller: all but the N−1
smallest by risk-weighted amount.

Reading adopted [RVV-FINMA Art. 14 Bst. b]: «risikogewichtet kleinsten» orders the names by risk-weighted
amount; equal amounts keep the order of the basket. -/
def counted (n defaulted : Nat) (names : List Name) : List Name :=
  (sortByWeight names).drop (currentN n defaulted - 1)

/-- A first-to-default swap (N = 1) leaves every name counted. -/
theorem first_to_default_all (names : List Name) :
    (counted 1 0 names).length = names.length := by
  simp [counted, currentN, length_sort]

/-- Exactly N−1 names are left out, or all of them if the basket is smaller. -/
theorem counted_length (n d : Nat) (names : List Name) :
    (counted n d names).length = names.length - (n - d - 1) := by
  simp [counted, currentN, length_sort]

/-- Each default brings one more name back into the count. -/
theorem default_adds_back (n d : Nat) (names : List Name) (h : d + 1 < n)
    (hl : n - d - 1 ≤ names.length) :
    (counted n (d + 1) names).length = (counted n d names).length + 1 := by
  rw [counted_length, counted_length]; omega

/-- **Art. 14 Bst. a.** For protection bought: the position towards a reference
entity is not reduced, and «ein Kreditäquivalent …, das höchstens der Summe der
noch ausstehenden, nicht abdiskontierten Prämienzahlungen entspricht», is added.
`creditEquivalent` is the bank's figure; it is capped at the premiums.

Reading adopted [RVV-FINMA Art. 14 Bst. a]: the provision places the credit equivalent in the position
«gegenüber der jeweiligen Schuldnerin oder dem jeweiligen Schuldner»; it is added
to the position towards the reference entity, as written. -/
def boughtPosition (position creditEquivalent outstandingPremiums : CHF) : CHF :=
  position + min creditEquivalent outstandingPremiums

theorem bought_not_reduced (p c o : CHF) : p ≤ boughtPosition p c o := by
  unfold boughtPosition; omega

/-- A third-to-default swap sold on five names: the two smallest by risk-weighted
amount (B and D) are left out. After one default (E), only D is left out. -/
def basket : List Name :=
  [⟨"A", 50, 10⟩, ⟨"B", 20, 10⟩, ⟨"C", 80, 10⟩, ⟨"D", 10, 10⟩, ⟨"E", 60, 10⟩]

example : (counted 3 0 basket).map (·.issuer) = ["A", "E", "C"] := by decide
example : (counted 3 1 (basket.filter (·.issuer != "E"))).map (·.issuer) = ["B", "A", "C"] := by
  decide

/-- Every provision cited in this module is in force from 2027. -/
theorem nth_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.RVV_FINMA.act.allInForce [("14", "a"), ("14", "b")] = true := by
  decide +kernel

end SwissLaw.ERV.Positions.NthToDefault
