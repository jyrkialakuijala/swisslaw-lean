import SwissLaw.ERV.LargeExposurePositions
import SwissLaw.Gen.Upcoming2027.RVV_FINMA
import SwissLaw.Gen.ERV

/-!
# Groups of connected counterparties — ERV Art. 109, RVV-FINMA Art. 1–2

Sources: ERV, SR 952.03, version of 24 January 2025; Verordnung der FINMA über die
Risikoverteilung (RVV-FINMA), SR 952.034.1, in force from 1 January 2027 (`Gen.Upcoming2027`).

ROADMAP 25. Art. 109 Abs. 1 Bst. a ERV joins counterparties that are linked by
control (RVV-FINMA Art. 1, `Positions.controls`) or by economic dependence
(Art. 2, `Positions.dependentByFlows` and the further cases of Abs. 2) into a
*Gruppe verbundener Gegenparteien*. Links chain: if A controls B and B depends
on C, all three are one group. Art. 96 Abs. 5 ERV then adds up the positions
of the group (`Concentration.groupPosition`).

This module computes the groups from a list of links, a union-find written as a
relabelling, and proves that the result is exactly the classes of
counterparties joined by a chain of links: linked counterparties share a group,
and counterparties that share a group are joined by a chain. Because the group
of a counterparty is given by a label, the groups partition the counterparties.

Counterparties are numbered; which pairs are linked is an *assessment* input
(control under Art. 1 Abs. 2 and dependence under Art. 2 Abs. 1 call for
judgement).
-/

namespace SwissLaw.ERV.Positions.Groups

/-- A link between two counterparties (in either direction). -/
abbrev Link := Nat × Nat

/-- Counterparties joined by a chain of links. -/
inductive Connected (links : List Link) : Nat → Nat → Prop where
  | refl (x : Nat) : Connected links x x
  | link {a b : Nat} : (a, b) ∈ links → Connected links a b
  | symm {a b : Nat} : Connected links a b → Connected links b a
  | trans {a b c : Nat} : Connected links a b → Connected links b c → Connected links a c

/-- One link: every counterparty labelled like `b` takes the label of `a`. -/
def step (lab : Nat → Nat) (l : Link) : Nat → Nat :=
  fun x => if lab x = lab l.2 then lab l.1 else lab x

/-- The label of each counterparty after all links: its group. -/
def labels (links : List Link) : Nat → Nat := links.foldl step id

theorem step_eq {lab : Nat → Nat} {x y : Nat} (l : Link) (h : lab x = lab y) :
    step lab l x = step lab l y := by
  simp only [step, h]

theorem foldl_eq (ls : List Link) {lab : Nat → Nat} {x y : Nat} (h : lab x = lab y) :
    ls.foldl step lab x = ls.foldl step lab y := by
  induction ls generalizing lab with
  | nil => exact h
  | cons l ls ih => exact ih (step_eq l h)

theorem foldl_linked (ls : List Link) (lab : Nat → Nat) {a b : Nat} (h : (a, b) ∈ ls) :
    ls.foldl step lab a = ls.foldl step lab b := by
  induction ls generalizing lab with
  | nil => simp at h
  | cons l ls ih =>
    simp only [List.foldl]
    rcases List.mem_cons.mp h with h | h
    · subst h
      apply foldl_eq
      simp [step]
    · exact ih _ h

/-- **Linked counterparties are in one group.** -/
theorem linked_same_group (links : List Link) {a b : Nat} (h : (a, b) ∈ links) :
    labels links a = labels links b :=
  foldl_linked links id h

/-- Every label is a counterparty connected to the one it labels. -/
theorem foldl_connected (all : List Link) (ls : List Link) (lab : Nat → Nat)
    (hs : ∀ l ∈ ls, l ∈ all) (inv : ∀ x, Connected all x (lab x)) :
    ∀ x, Connected all x (ls.foldl step lab x) := by
  induction ls generalizing lab with
  | nil => exact inv
  | cons l ls ih =>
    apply ih _ (fun m hm => hs m (by simp [hm]))
    intro x
    simp only [step]
    split
    · rename_i hx
      -- x is connected to lab x = lab b, b to a (the link), a to lab a
      have h1 : Connected all x (lab l.2) := hx ▸ inv x
      have h2 : Connected all l.2 l.1 := .symm (.link (hs l (by simp)))
      exact .trans h1 (.trans (.symm (inv l.2)) (.trans h2 (inv l.1)))
    · exact inv x

/-- **Counterparties in one group are joined by a chain of links.** -/
theorem same_group_connected (links : List Link) {x y : Nat}
    (h : labels links x = labels links y) : Connected links x y := by
  have hx := foldl_connected links links id (fun _ h => h) (fun x => .refl x) x
  have hy := foldl_connected links links id (fun _ h => h) (fun x => .refl x) y
  unfold labels at h
  rw [h] at hx
  exact .trans hx (.symm hy)

/-- Being connected and being in one group are the same. -/
theorem connected_iff (links : List Link) (x y : Nat) :
    Connected links x y ↔ labels links x = labels links y := by
  constructor
  · intro h
    induction h with
    | refl => rfl
    | link h => exact linked_same_group links h
    | symm _ ih => exact ih.symm
    | trans _ _ ih1 ih2 => exact ih1.trans ih2
  · exact same_group_connected links

/-- The groups of a list of counterparties: one list per label, in order of first
appearance. -/
def groups (links : List Link) (cps : List Nat) : List (List Nat) :=
  let lab := labels links
  (cps.map lab).eraseDups.map fun r => cps.filter (lab · == r)

/-- Each counterparty is in exactly one group: the groups partition the list. -/
theorem in_group_iff (links : List Link) (cps : List Nat) (x y : Nat) (hy : y ∈ cps) :
    y ∈ cps.filter (labels links · == labels links x) ↔ Connected links x y := by
  rw [connected_iff, List.mem_filter, beq_iff_eq]
  exact ⟨fun h => h.2.symm, fun h => ⟨hy, h.symm⟩⟩

/-- Five counterparties: 0 controls 1 (Art. 1), 1 depends on 2 (Art. 2), and 3
depends on 4. Two groups. -/
example : groups [(0, 1), (1, 2), (3, 4)] [0, 1, 2, 3, 4] = [[0, 1, 2], [3, 4]] := by decide
/-- A counterparty without links is a group of its own. -/
example : groups [(0, 1)] [0, 1, 2] = [[0, 1], [2]] := by decide

/-- Every provision cited in this module is in force. -/
theorem groups_provisions_in_force :
    SwissLaw.Gen.Upcoming2027.RVV_FINMA.act.allInForce [("1", "1"), ("1", "3"), ("2", "1"), ("2", "2")]
      = true ∧
    SwissLaw.Gen.ERV.act.allInForce [("96", "5"), ("109", "1/a")] = true := by
  constructor <;> decide +kernel

end SwissLaw.ERV.Positions.Groups
