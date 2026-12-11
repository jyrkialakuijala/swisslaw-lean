import SwissLaw.Money
import SwissLaw.Gen.FINMA_GebV

/-!
# Gebühren und Aufsichtsabgabe der FINMA — FINMA-GebV

Source: Verordnung über die Erhebung von Gebühren und Abgaben durch die
Eidgenössische Finanzmarktaufsicht (FINMA-Gebühren- und Abgabeverordnung,
FINMA-GebV) vom 15. Oktober 2008, SR 956.122, version of 1 March 2024; enabling
provision Art. 15 FINMAG.

Modelled: the hourly rate (Art. 8 Abs. 4), the surcharge (Art. 9), the refund
threshold on leaving supervision (Art. 13 Abs. 3), and the base levy for the
other banks and securities firms (Art. 16 Abs. 1 Bst. b). The variable levy
(Art. 17–18) divides FINMA's costs among those supervised and needs figures of
the whole sector; it is not modelled.
-/

namespace SwissLaw.FINMAG.Levy

/-- **Art. 8 Abs. 4 FINMA-GebV.** «Der Stundenansatz für die Gebühren beträgt je
nach Funktionsstufe der ausführenden Person innerhalb der FINMA und Bedeutung der
Sache für die gebührenpflichtige Person 100–500 Franken.» -/
def hourlyRateAllowed (r : CHF) : Bool := 100 ≤ r && r ≤ 500

/-- **Art. 9 FINMA-GebV.** «Die FINMA kann einen Zuschlag von bis zu 50 Prozent der
ordentlichen Gebühr … erheben», for work done urgently on request or outside
normal working hours. -/
def surchargeAllowed (fee surcharge : CHF) : Bool := 2 * surcharge ≤ fee

/-- With the surcharge, an hour costs at most 750 francs. -/
theorem hour_with_surcharge_le (r s : CHF) (hr : hourlyRateAllowed r = true)
    (hs : surchargeAllowed r s = true) : r + s ≤ 750 := by
  simp [hourlyRateAllowed, surchargeAllowed] at hr hs
  omega

/-- **Art. 13 Abs. 3 FINMA-GebV.** «Ein Rückerstattungsanspruch gestützt auf
Absatz 2 besteht bei der Beendigung der Abgabepflicht erst ab einem Betrag von
1 000 Franken.» The amount refunded when the levy was paid for the whole year
but supervision ended earlier («pro rata temporis», Abs. 2): the overpayment if
it reaches 1 000 francs, otherwise nothing. -/
def refund (overpaid : CHF) : CHF := if overpaid ≥ 1000 then overpaid else 0

/-- «ab einem Betrag von 1 000 Franken» includes 1 000 itself. -/
theorem refund_boundary : refund 999 = 0 ∧ refund 1000 = 1000 := by decide

/-- **Art. 16 Abs. 1 Bst. b FINMA-GebV**, the base levy per year «im Bereich der
übrigen Banken und Wertpapierhäuser»: «15 000 Franken je Bank und je
Pfandbriefzentrale», «10 000 Franken je Wertpapierhaus», and «150 000 Franken
pauschal für mehr als zehn nach Artikel 17 Buchstabe a der Bankenverordnung vom
30. April 2014 (BankV) zusammengeschlossene Banken und Wertpapierhäuser».

For a group joined under Art. 17 Bst. a BankV with `banks` banks and `firms`
securities firms. Reading adopted: the lump sum («pauschal») replaces the amounts
per institution; it does not add to them. -/
def groupBase (banks firms : Nat) : CHF :=
  if banks + firms > 10 then 150000 else 15000 * banks + 10000 * firms

/-- For a group of banks only, the lump sum acts as a cap: the levy is the smaller
of 15 000 per bank and 150 000, so it never falls or jumps as a bank joins. -/
theorem banks_only (n : Nat) : groupBase n 0 = min (15000 * n) 150000 := by
  unfold groupBase
  split <;> omega

theorem banks_only_monotone (n : Nat) : groupBase n 0 ≤ groupBase (n + 1) 0 := by
  rw [banks_only, banks_only]
  omega

/-- The lump sum never exceeds what ten banks pay individually. -/
theorem groupBase_le (b f : Nat) : groupBase b f ≤ 150000 ∨ b + f ≤ 10 := by
  unfold groupBase
  split <;> omega

/-- With securities firms the lump sum is not a cap: ten firms pay 100 000, an
eleventh brings the group to 150 000, 50 000 more for one firm whose own amount
is 10 000. -/
theorem firms_step : groupBase 0 10 = 100000 ∧ groupBase 0 11 = 150000 := by decide

theorem levy_provisions_in_force :
    SwissLaw.Gen.FINMA_GebV.act.allInForce
      [("8", "4"), ("9", ""), ("13", "2"), ("13", "3"), ("16", "1/b/1"), ("16", "1/b/2"), ("16", "1/b/3")] = true := by
  decide +kernel

end SwissLaw.FINMAG.Levy
