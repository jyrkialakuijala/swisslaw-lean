import SwissLaw.Basic
import SwissLaw.ERV.OutputFloor
import SwissLaw.Gen.ERV

/-!
# Transitional provisions — ERV Art. 148d–148i

ROADMAP 20. The transitional provisions of the change of 29 November 2023 as
parameters that depend on the date. The phase-in of the output floor (Art. 148e)
is in `SwissLaw.ERV.OutputFloor`, and the gone-concern relief of Art. 148d is in
`SwissLaw.ERV.Systemic` (`domesticTransitional`). This module adds the
equity-weight phase-in (Art. 148g), the use of ratings based on an implicit
state guarantee (Art. 148f), the recipient of large-exposure reports (Art.
148h), and the scope of the original loan-to-value value (Art. 148i). It proves
that every phase-in has ended by 1 January 2028.

The day numbers below are those of `Date.toDays`, checked by `days_checked`.
-/

namespace SwissLaw.ERV.Transitional

open SwissLaw

/-- 1 January 2025, 31 December 2025, 31 December 2026, 31 December 2027,
1 January 2028. -/
def d20250101 : Nat := 739557
def d20251231 : Nat := 739921
def d20261231 : Nat := 740286
def d20271231 : Nat := 740651
def d20280101 : Nat := 740652

theorem days_checked :
    [(Date.mk 2025 1 1).toDays, (Date.mk 2025 12 31).toDays, (Date.mk 2026 12 31).toDays,
      (Date.mk 2027 12 31).toDays, (Date.mk 2028 1 1).toDays]
      = [d20250101, d20251231, d20261231, d20271231, d20280101] := by decide

/-- The two classes of Art. 148g: Anhang 4 Ziff. 3 (unlisted equity for
short-term resale, venture capital and the like) and Ziff. 4 («Übrige Instrumente
mit Beteiligungscharakter»). -/
inductive EquityClass where
  | speculative
  | other
  deriving DecidableEq, Repr

/-- **Anhang 4 ERV.** The weights once the transition is over: 400 % (Ziff. 3)
and «250 %» (Ziff. 4). -/
def finalWeight : EquityClass → Nat
  | .speculative => 400
  | .other => 250

/-- **Art. 148g ERV.** Abs. 1 (Ziff. 3): «a. ab 1. Januar 2025: 220 Prozent; b. ab
31. Dezember 2025: 280 Prozent; c. ab 31. Dezember 2026 bis 30. Dezember 2027: 340
Prozent.» Abs. 2 (Ziff. 4): 160, 190 and 220 %. Abs. 3: «Die Absätze 1 und 2
gelten nicht für Banken, die den IRB anwenden.» In percent.

Reading adopted [ERV Art. 148g]: from 31 December 2027 the weights of Anhang 4 apply in full;
before 1 January 2025 the article was not in force, and the function returns the
Anhang 4 weight for those dates too. -/
def equityWeight (on : Date) (irb : Bool) (c : EquityClass) : Nat :=
  let t := on.toDays
  if irb || t < d20250101 || t ≥ d20271231 then finalWeight c
  else match c with
    | .speculative => if t < d20251231 then 220 else if t < d20261231 then 280 else 340
    | .other => if t < d20251231 then 160 else if t < d20261231 then 190 else 220

example : equityWeight ⟨2025, 6, 30⟩ false .speculative = 220 := by decide
example : equityWeight ⟨2025, 12, 31⟩ false .speculative = 280 := by decide
example : equityWeight ⟨2027, 12, 30⟩ false .other = 220 := by decide
example : equityWeight ⟨2027, 12, 31⟩ false .other = 250 := by decide
example : equityWeight ⟨2026, 6, 30⟩ true .speculative = 400 := by decide

/-- Within the transition, the weight never falls as time passes. -/
theorem equityWeight_mono (c : EquityClass) {d e : Date} (h1 : ¬ d.toDays < d20250101)
    (h : d.toDays ≤ e.toDays) :
    equityWeight d false c ≤ equityWeight e false c := by
  unfold equityWeight finalWeight d20250101 d20251231 d20261231 d20271231 at *
  generalize d.toDays = x at *
  generalize e.toDays = y at *
  cases c <;> simp only [Bool.false_or, Bool.or_eq_true, decide_eq_true_eq] <;>
    repeat' split
  all_goals omega

/-- The transitional weight is never above the final one. -/
theorem equityWeight_le_final (on : Date) (irb : Bool) (c : EquityClass) :
    equityWeight on irb c ≤ finalWeight c := by
  unfold equityWeight
  generalize on.toDays = x
  cases c <;> simp only [finalWeight] <;> repeat' split
  all_goals omega

/-- **Art. 148f ERV.** «Bis am 31. Dezember 2027 dürfen externe Ratings, die sich
auf eine implizite Staatsgarantie abstützen, für die Risikogewichtung von
Positionen gegenüber Banken verwendet werden, falls kein entsprechendes externes
Rating existiert, das sich nicht auf eine implizite Staatsgarantie abstützt.» -/
def guaranteeRatingUsable (on : Date) (otherRatingExists : Bool) : Bool :=
  on.toDays ≤ d20271231 && !otherRatingExists

/-- Who receives the reports of Art. 100 Abs. 2 and 102. -/
inductive Recipient where
  | snb
  | finma
  deriving DecidableEq, Repr

/-- **Art. 148h ERV.** Reports «mit einem Meldestichtag bis einschliesslich 31.
Dezember 2025 sind anstelle der FINMA der Schweizerischen Nationalbank
zuzustellen». -/
def reportRecipient (reportingDate : Date) : Recipient :=
  if reportingDate.toDays ≤ d20251231 then .snb else .finma

example : reportRecipient ⟨2025, 12, 31⟩ = .snb := by decide
example : reportRecipient ⟨2026, 3, 31⟩ = .finma := by decide

/-- **Art. 148i ERV.** Art. 72b Abs. 1, 2 and 5 (the original loan-to-value
value) apply to positions that existed before the change of 29 November 2023
came into force «erst bei Kreditvergabe bei Neugeschäften und
Krediterhöhungen». -/
def originalValueRulesApply (existedBefore newBusinessOrIncrease : Bool) : Bool :=
  !existedBefore || newBusinessOrIncrease

/-- **All phase-ins are over by 1 January 2028**: the output floor is 72.5 %, the
equity weights are those of Anhang 4, and ratings based on a state guarantee are
no longer usable. -/
theorem all_ended (on : Date) (h : on.toDays ≥ d20280101) :
    OutputFloor.floorPermille on = 725 ∧
    (∀ irb c, equityWeight on irb c = finalWeight c) ∧
    (∀ o, guaranteeRatingUsable on o = false) := by
  unfold d20280101 at h
  refine ⟨?_, ?_, ?_⟩
  · unfold OutputFloor.floorPermille
    generalize on.toDays = x at *
    repeat' split
    all_goals omega
  · intro irb c
    unfold equityWeight d20271231
    have : on.toDays ≥ 740651 := by omega
    simp [this]
  · intro o
    unfold guaranteeRatingUsable d20271231
    have : ¬ on.toDays ≤ 740651 := by omega
    simp [this]

/-- Every provision cited in this module is in force. -/
theorem transitional_provisions_in_force :
    SwissLaw.Gen.ERV.act.allInForce
      [("72b", "1"), ("72b", "2"), ("72b", "5"), ("148e", ""), ("148f", ""), ("148g", "1"),
       ("148g", "2"), ("148g", "3"), ("148h", ""), ("148i", "")]
      = true := by
  decide +kernel

end SwissLaw.ERV.Transitional
