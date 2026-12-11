import SwissLaw.Money
import SwissLaw.Gen.KKV

/-!
# Risikoverteilung der Effektenfonds — Art. 78–83 KKV

Source: Verordnung über die kollektiven Kapitalanlagen (Kollektivanlagenverordnung,
KKV) vom 22. November 2006, SR 951.311, version of 25 November 2025; enabling
provision Art. 57 KAG.

A fund's holdings are given per issuer, as basis points of the fund's assets
(«des Fondsvermögens»). Companies that form a group under international
accounting rules count as one issuer (Art. 81 Abs. 5); the caller aggregates
them, as it aggregates securities and money-market instruments of one issuer.

Results:
* `at_least_sixteen`: a fund fully invested under Art. 78 Abs. 1 and 2 holds at
  least 16 issuers, and `sixteen_suffice` shows 16 are enough;
* `index_at_least_five`: an index fund under Art. 82 needs only 5, and
  `index_five_suffice` shows a portfolio with 5;
* `public_at_least_three`: under Art. 83 Abs. 1 alone, three issuers suffice
  and are needed.
-/

namespace SwissLaw.KAG.Diversification

/-- Each issuer's share of the fund's assets, in basis points. -/
abbrev Holdings := List BasisPoints

/-- Whether the fund is fully invested in these issuers. -/
def fullyInvested (h : Holdings) : Prop := h.sum = pct 100

instance (h : Holdings) : Decidable (fullyInvested h) := inferInstanceAs (Decidable (_ = _))

/-- **Art. 78 Abs. 1 KKV.** «Die Fondsleitung und die SICAV dürfen einschliesslich
der derivativen Finanzinstrumente höchstens 10 Prozent des Fondsvermögens in
Effekten oder Geldmarktinstrumenten desselben Emittenten anlegen.» -/
def art78abs1 (h : Holdings) : Bool := h.all (· ≤ pct 10)

/-- The issuers «bei welchen mehr als 5 Prozent des Fondsvermögens angelegt sind»,
and the sum of their shares. -/
def aboveFive (h : Holdings) : Nat := (h.filter (· > pct 5)).sum

/-- **Art. 78 Abs. 2 KKV.** «Der Gesamtwert der Effekten und Geldmarktinstrumente
der Emittenten, bei welchen mehr als 5 Prozent des Fondsvermögens angelegt sind,
darf 40 Prozent des Fondsvermögens nicht übersteigen.» -/
def art78abs2 (h : Holdings) : Bool := aboveFive h ≤ pct 40

/-- Both limits of Art. 78 for an ordinary securities fund. -/
def art78 (h : Holdings) : Bool := art78abs1 h && art78abs2 h

/-- The counting step: under the 10 % cap, each issuer carries at most 10 %, and
one above 5 % «costs» its excess over 5 % from the 40 % budget. -/
theorem twice_sum_le (h : Holdings) (hc : art78abs1 h = true) :
    2 * h.sum ≤ pct 10 * h.length + aboveFive h := by
  induction h with
  | nil => simp [aboveFive]
  | cons x t ih =>
    simp only [art78abs1, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hc
    have ih := ih (by simpa [art78abs1] using hc.2)
    have hx := hc.1
    simp only [aboveFive, pct] at ih hx ⊢
    by_cases hb : x > 500
    · simp [hb] at ih ⊢; omega
    · simp [hb] at ih ⊢; omega

/-- **At least 16 issuers.** A securities fund fully invested within Art. 78 Abs. 1
and 2 KKV holds at least 16 issuers: four at 10 % use up the 40 %, and the
remaining 60 % can sit only with issuers at 5 % or less. -/
theorem at_least_sixteen (h : Holdings) (hc : art78 h = true) (hf : fullyInvested h) :
    16 ≤ h.length := by
  simp only [art78, Bool.and_eq_true] at hc
  have k := twice_sum_le h hc.1
  have b : aboveFive h ≤ pct 40 := by simpa [art78abs2] using hc.2
  simp only [fullyInvested, pct] at hf k b
  omega

/-- **16 are enough:** four issuers at 10 % and twelve at exactly 5 % (which do not
count towards the 40 %, «mehr als 5 Prozent»). -/
theorem sixteen_suffice :
    let h : Holdings := List.replicate 4 (pct 10) ++ List.replicate 12 (pct 5)
    art78 h = true ∧ fullyInvested h ∧ h.length = 16 := by decide

/-! ## Index funds (Art. 82) -/

/-- **Art. 82 Abs. 1 and 2 KKV.** An index fund may hold «höchstens 20 Prozent des
Fondsvermögens in Effekten oder Geldmarktinstrumenten desselben Emittenten»;
«Die Limite erhöht sich auf 35 Prozent für Effekten oder Geldmarktinstrumente
desselben Emittenten, die auf geregelten Märkten stark dominieren. Diese Ausnahme
kann nur für einen einzigen Emittenten beansprucht werden.» By Abs. 3 these
holdings do not count towards the 40 % of Art. 78 Abs. 2. -/
def art82 (h : Holdings) : Bool :=
  h.all (· ≤ pct 35) && (h.filter (· > pct 20)).length ≤ 1

theorem index_sum_le (h : Holdings) (ha : h.all (· ≤ pct 35) = true) :
    h.sum ≤ pct 20 * h.length + (pct 35 - pct 20) * (h.filter (· > pct 20)).length := by
  induction h with
  | nil => simp
  | cons x t ih =>
    simp only [List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at ha
    have ih := ih ha.2
    have hx := ha.1
    simp only [pct] at ih hx ⊢
    by_cases hb : x > 2000
    · simp [hb] at ih ⊢; omega
    · simp [hb] at ih ⊢; omega

/-- **At least 5 issuers for an index fund:** 35 % + 3 × 20 % leaves 5 %. -/
theorem index_at_least_five (h : Holdings) (hc : art82 h = true) (hf : fullyInvested h) :
    5 ≤ h.length := by
  simp only [art82, Bool.and_eq_true, decide_eq_true_eq] at hc
  have k := index_sum_le h hc.1
  have h2 := hc.2
  simp only [fullyInvested, pct] at hf k h2
  omega

theorem index_five_suffice :
    let h : Holdings := [pct 35, pct 20, pct 20, pct 20, pct 5]
    art82 h = true ∧ fullyInvested h ∧ h.length = 5 := by decide

/-! ## Public issuers (Art. 83 Abs. 1) -/

/-- **Art. 83 Abs. 1 KKV.** «höchstens 35 Prozent des Fondsvermögens in Effekten
oder Geldmarktinstrumenten desselben Emittenten», for issuers or guarantors of
Bst. a–c; by Abs. 4 these do not count towards the 40 %. -/
def art83abs1 (h : Holdings) : Bool := h.all (· ≤ pct 35)

theorem public_sum_le (h : Holdings) (ha : art83abs1 h = true) : h.sum ≤ pct 35 * h.length := by
  induction h with
  | nil => simp
  | cons x t ih =>
    simp only [art83abs1, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at ha ih
    have := ih ha.2
    simp only [List.sum_cons, List.length_cons, pct] at this ha ⊢
    omega

/-- Three public issuers suffice (35 % + 35 % + 30 %) and are needed. -/
theorem public_at_least_three (h : Holdings) (hc : art83abs1 h = true) (hf : fullyInvested h) :
    3 ≤ h.length := by
  have := public_sum_le h hc
  simp only [fullyInvested, pct] at hf this
  omega

theorem public_three_suffice : art83abs1 [pct 35, pct 35, pct 30] = true ∧
    fullyInvested [pct 35, pct 35, pct 30] := by decide

/-- The provisions modelled here are in force in the version the generated
structure records. -/
theorem diversification_provisions_in_force :
    SwissLaw.Gen.KKV.act.allInForce
      [("78", "1"), ("78", "2"), ("82", "1"), ("82", "2"), ("82", "3"), ("83", "1"), ("83", "4")] = true := by
  decide +kernel

end SwissLaw.KAG.Diversification
