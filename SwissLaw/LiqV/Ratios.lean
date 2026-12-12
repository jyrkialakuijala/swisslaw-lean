import SwissLaw.Money
import SwissLaw.Gen.LiqV

/-!
# Liquiditätsquoten — LCR und NSFR (Art. 12–17h LiqV)

Source: Verordnung über die Liquidität der Banken und Wertpapierhäuser
(Liquiditätsverordnung, LiqV) vom 30. November 2012, SR 952.06, version of
1 January 2025.

The amounts weighted by the outflow and inflow rates of Anhänge 2 and 3, and
the available and required stable funding of Anhänge 4 and 5, are inputs.
-/

namespace SwissLaw.LiqV

/-! ## Liquidity Coverage Ratio (Art. 12–16) -/

/-- The stock of high-quality liquid assets by category (Art. 15 Abs. 2), at
market value before haircuts. -/
structure HqlaStock where
  /-- Kategorie 1 (Art. 15a). -/
  level1 : CHF
  /-- Kategorie 2a (Art. 15b Abs. 1). -/
  level2a : CHF
  /-- Kategorie 2b (Art. 15b). -/
  level2b : CHF
  deriving Repr

/-- **Art. 15c Abs. 2 Bst. a LiqV**: «die Wertabschläge von 15 und 50 Prozent
nach Artikel 15b Absätze 4 und 6» are deducted first. -/
def HqlaStock.afterHaircuts (h : HqlaStock) : HqlaStock :=
  ⟨h.level1, h.level2a * 85 / 100, h.level2b * 50 / 100⟩

/-- **Art. 15c Abs. 1 LiqV.** «a. Aktiva der Kategorie 1: unbegrenzt; b. Aktiva
der Kategorie 2b allein: bis zu einer Obergrenze von 15 Prozent; c. Aktiva der
Kategorie 2a und 2b zusammen: bis zu einer Obergrenze von 40 Prozent.»

Reading adopted [LiqV Art. 15c Abs. 1]: the caps refer to the eligible stock after the caps are
applied, as in the Basel standard (LCR30.45–30.46). The eligible amounts are
the largest whole-franc amounts that meet both caps exactly:
* category 2a counts up to 2/3 of category 1 (so that categories 2a and 2b
  stay within 40 %: `3·E ≤ 2·L1`);
* category 2b counts up to what keeps it within 15 % of the eligible total
  (`85·b ≤ 15·(L1 + a)`) and within the room the 40 % cap leaves.
Taking category 2a first gives the largest eligible total, since more 2a only
loosens the limit on 2b.

Returns the eligible amounts of category 2a and of category 2b. -/
def eligibleLevel2 (h : HqlaStock) : CHF × CHF :=
  let h := h.afterHaircuts
  let cap40 := 2 * h.level1 / 3
  let a := min h.level2a cap40
  let b := min h.level2b (min ((15 * h.level1 + 15 * a) / 85) (cap40 - a))
  (a, b)

/-- The eligible HQLA stock (numerator of the LCR, Art. 13 Bst. a). -/
def eligibleHqla (h : HqlaStock) : CHF :=
  h.level1 + (eligibleLevel2 h).1 + (eligibleLevel2 h).2

/-- Cash flows expected in the 30-day stress scenario, already weighted by the
rates of Anhang 2 and 3 (Art. 16 Abs. 3 and 5). -/
structure Flows where
  outflows : CHF
  inflows : CHF
  deriving Repr

/-- **Art. 16 Abs. 1 and 2 LiqV.** «Der Nettomittelabfluss berechnet sich aus
den gesamten Mittelabflüssen …, abzüglich der gesamten Mittelzuflüsse …» and
«Bei der Berechnung dürfen die zu erwartenden Mittelzuflüsse nur bis zu einer
Gesamthöhe von 75 Prozent der zu erwartenden Mittelabflüsse berücksichtigt
werden.» -/
def netOutflow (f : Flows) : CHF := f.outflows - min f.inflows (75 * f.outflows / 100)

/-- **Art. 13 and 14 Abs. 1 LiqV.** «Die Bank erfüllt die Anforderungen an die
LCR, wenn der Quotient nach Artikel 13 mindestens 1 ist.» With a net outflow of
zero the requirement is met. -/
def meetsLcr (h : HqlaStock) (f : Flows) : Prop := netOutflow f ≤ eligibleHqla h

instance (h : HqlaStock) (f : Flows) : Decidable (meetsLcr h f) := by
  unfold meetsLcr; infer_instance

/-! ## Net Stable Funding Ratio (Art. 17f–17h) -/

/-- Available and required stable funding (Art. 17g), computed under
Art. 17k and 17m. -/
structure StableFunding where
  asf : CHF
  rsf : CHF
  deriving Repr

/-- **Art. 17h Abs. 1 LiqV.** «Die Bank erfüllt die Anforderungen an die NSFR,
wenn der Quotient nach Artikel 17g mindestens 1 ist.» -/
def meetsNsfr (s : StableFunding) : Prop := s.rsf ≤ s.asf

/-- **Art. 17h Abs. 4 LiqV.** Institutions in a group that FINMA allows to meet
the NSFR in aggregate «müssen jedoch eigenständig mindestens eine NSFR von 0,8
aufweisen». -/
def meetsNsfrStandalone (s : StableFunding) : Prop := atLeastRate s.asf s.rsf 8000

instance (s : StableFunding) : Decidable (meetsNsfr s) := by unfold meetsNsfr; infer_instance
instance (s : StableFunding) : Decidable (meetsNsfrStandalone s) := by
  unfold meetsNsfrStandalone; infer_instance

/-! ## Consequences -/

/-- The caps of Art. 15c Abs. 1 hold for the eligible stock: category 2 is at
most 40 % of the eligible total, and category 2b at most 15 %. -/
theorem caps_hold (h : HqlaStock) :
    atMostRate ((eligibleLevel2 h).1 + (eligibleLevel2 h).2) (eligibleHqla h) 4000 ∧
    atMostRate (eligibleLevel2 h).2 (eligibleHqla h) 1500 := by
  unfold eligibleHqla eligibleLevel2 atMostRate HqlaStock.afterHaircuts
  simp only
  constructor <;> omega

/-- Category 1 assets always count in full. -/
theorem level1_counts (h : HqlaStock) : h.level1 ≤ eligibleHqla h := by
  unfold eligibleHqla; omega

/-- Because inflows count only up to 75 % of outflows, the net outflow is
always at least a quarter of the outflows: a bank must hold HQLA of at least
25 % of its stressed outflows, however large its inflows. -/
theorem netOutflow_ge_quarter (f : Flows) : f.outflows / 4 ≤ netOutflow f := by
  unfold netOutflow; omega

theorem lcr_needs_quarter (h : HqlaStock) (f : Flows) (hl : meetsLcr h f) :
    f.outflows / 4 ≤ eligibleHqla h :=
  Nat.le_trans (netOutflow_ge_quarter f) hl

/-- More category-1 assets never hurt. -/
theorem lcr_mono_level1 (h : HqlaStock) (f : Flows) (x : CHF) (hl : meetsLcr h f) :
    meetsLcr { h with level1 := h.level1 + x } f := by
  unfold meetsLcr eligibleHqla eligibleLevel2 HqlaStock.afterHaircuts at *
  simp only at *
  have h1 : 2 * h.level1 / 3 ≤ 2 * (h.level1 + x) / 3 := Nat.div_le_div_right (by omega)
  have h2 : ∀ a a' : Nat, a ≤ a' → (15 * h.level1 + 15 * a) / 85 ≤ (15 * (h.level1 + x) + 15 * a') / 85 :=
    fun a a' ha => Nat.div_le_div_right (by omega)
  have h3 := h2 (min (h.level2a * 85 / 100) (2 * h.level1 / 3))
    (min (h.level2a * 85 / 100) (2 * (h.level1 + x) / 3)) (by omega)
  omega

/-- More category-2a assets never hurt: what 2a gains, 2b loses at most under the 40 % cap. -/
theorem lcr_mono_level2a (h : HqlaStock) (f : Flows) (x : CHF) (hl : meetsLcr h f) :
    meetsLcr { h with level2a := h.level2a + x } f := by
  unfold meetsLcr eligibleHqla eligibleLevel2 HqlaStock.afterHaircuts at *
  simp only at *
  have h1 : h.level2a * 85 / 100 ≤ (h.level2a + x) * 85 / 100 := Nat.div_le_div_right (by omega)
  have h2 : ∀ a a' : Nat, a ≤ a' → (15 * h.level1 + 15 * a) / 85 ≤ (15 * h.level1 + 15 * a') / 85 :=
    fun a a' ha => Nat.div_le_div_right (by omega)
  have h3 := h2 (min (h.level2a * 85 / 100) (2 * h.level1 / 3))
    (min ((h.level2a + x) * 85 / 100) (2 * h.level1 / 3)) (by omega)
  omega

/-- More category-2b assets never hurt. -/
theorem lcr_mono_level2b (h : HqlaStock) (f : Flows) (x : CHF) (hl : meetsLcr h f) :
    meetsLcr { h with level2b := h.level2b + x } f := by
  unfold meetsLcr eligibleHqla eligibleLevel2 HqlaStock.afterHaircuts at *
  simp only at *
  have h1 : h.level2b * 50 / 100 ≤ (h.level2b + x) * 50 / 100 := Nat.div_le_div_right (by omega)
  omega

/-- The net outflow grows with the outflows: another outflow line never lowers it. -/
theorem netOutflow_mono (o i x : CHF) : netOutflow ⟨o, i⟩ ≤ netOutflow ⟨o + x, i⟩ := by
  unfold netOutflow
  simp only
  omega

/-- Another outflow line never helps: a bank that meets the LCR with it meets it without it. -/
theorem lcr_anti_outflows (h : HqlaStock) (o i x : CHF) (hl : meetsLcr h ⟨o + x, i⟩) :
    meetsLcr h ⟨o, i⟩ :=
  Nat.le_trans (netOutflow_mono o i x) hl

/-- More inflows never hurt. -/
theorem lcr_mono_inflows (h : HqlaStock) (o i x : CHF) (hl : meetsLcr h ⟨o, i⟩) :
    meetsLcr h ⟨o, i + x⟩ := by
  unfold meetsLcr netOutflow at *
  simp only at *
  omega

/-- **Inflows above 75 % of the outflows are irrelevant** (Art. 16 Abs. 2): the net outflow, and
so the LCR, is the same as with inflows of exactly 75 % of the outflows. -/
theorem inflows_above_cap_irrelevant (o i : CHF) (hi : 75 * o / 100 ≤ i) :
    netOutflow ⟨o, i⟩ = netOutflow ⟨o, 75 * o / 100⟩ := by
  unfold netOutflow
  simp only
  omega

/-- Below the cap every franc of inflow counts: the net outflow falls franc for franc. -/
theorem inflows_below_cap_count (o i : CHF) (hi : i ≤ 75 * o / 100) :
    netOutflow ⟨o, i⟩ = o - i := by
  unfold netOutflow
  simp only
  omega

/-- The stand-alone floor is 0,8: 80 of available against 100 of required stable funding meets it,
79 does not. -/
example : meetsNsfrStandalone ⟨80, 100⟩ ∧ ¬ meetsNsfrStandalone ⟨79, 100⟩ := by decide

/-- Meeting the full NSFR implies meeting the stand-alone floor of 0,8. -/
theorem nsfr_imp_standalone (s : StableFunding) (h : meetsNsfr s) : meetsNsfrStandalone s := by
  unfold meetsNsfr meetsNsfrStandalone atLeastRate at *; omega

/-- A stock of only category 2b assets counts for nothing: 2b is capped at a
quarter of category 1. -/
example : eligibleHqla ⟨0, 0, 1000000⟩ = 0 := by decide

/-- 100 of category 1 and 100 of category 2a (85 after the 15 % haircut): the
40 % cap binds, since 2/3 of 100 is 66. -/
example : eligibleHqla ⟨100, 100, 0⟩ = 166 := by decide

/-- 1000 of category 1, 200 of 2a (170 after haircut) and 400 of 2b (200 after
the 50 % haircut): 2b is limited to 15/85 of 1170, that is 206, so all 200
count; the total of 1370 holds 26.9 % in category 2. -/
example : eligibleHqla ⟨1000, 200, 400⟩ = 1370 := by decide

/-- Every provision formalized here is in force in the generated structure of
the LiqV. -/
theorem ratios_provisions_in_force :
    Gen.LiqV.act.allInForce
      [("12", "1"), ("13", "a"), ("13", "b"), ("14", "1"), ("15", "2/a"), ("15", "2/b"),
       ("15c", "1/a"), ("15c", "1/b"), ("15c", "1/c"), ("15c", "2/a"), ("16", "1"), ("16", "2"),
       ("17f", "1"), ("17g", "a"), ("17g", "b"), ("17h", "1"), ("17h", "4")] = true := by
  decide +kernel

end SwissLaw.LiqV
