import SwissLaw.FIDLEG.Conduct

/-!
# Interessenkonflikte und Entschädigungen durch Dritte — Art. 25 und 26 FIDLEG

Source: Bundesgesetz über die Finanzdienstleistungen (Finanzdienstleistungsgesetz,
FIDLEG) vom 15. Juni 2019, SR 950.1, version of 1 October 2026.

When a conflict of interest must be disclosed (Art. 25), and when a financial
service provider may keep compensation received from third parties (Art. 26):
only after prior, express information and the client's waiver, or by passing it
on in full.

Whether the organisational measures are «angemessen», and whether a
disadvantage to the client can be excluded, are assessments the caller
supplies. The conduct the Federal Council declares inadmissible in every case
(Art. 25 Abs. 3) is left to the ordinance and not modelled.

Art. 25 and 26 stand in the 3rd chapter of title 2 («Organisation»), so the
exception of Art. 20 Abs. 1 for institutional clients, which covers only the
2nd chapter, does not reach them.
-/

namespace SwissLaw.FIDLEG.Payments

/-! ## Art. 25: conflicts of interest -/

/-- A conflict of interest in the provision of a financial service. Both fields
are *assessments*. -/
structure Conflict where
  /-- **Art. 25 Abs. 1 FIDLEG.** «Finanzdienstleister treffen angemessene
  organisatorische Vorkehrungen, um Interessenkonflikte, die bei der Erbringung
  von Finanzdienstleistungen entstehen können, zu vermeiden oder die
  Benachteiligung der Kundinnen und Kunden durch Interessenkonflikte
  auszuschliessen.» -/
  adequateMeasures : Bool
  /-- Whether, with those measures, a disadvantage to the client is excluded. -/
  disadvantageExcluded : Bool
  deriving DecidableEq, Repr

/-- **Art. 25 Abs. 2 FIDLEG.** «Kann eine Benachteiligung der Kundinnen und
Kunden nicht ausgeschlossen werden, so ist ihnen dies offenzulegen.» -/
def Conflict.mustDisclose (c : Conflict) : Bool := !c.disadvantageExcluded

/-- Whether the provider complies with Art. 25 Abs. 1–2 for this conflict.

Reading adopted [FIDLEG Art. 25 Abs. 1; FIDLEG Art. 25 Abs. 2]: disclosure under Abs. 2 is a second line, not a substitute for
the measures of Abs. 1: both are needed where a disadvantage remains. -/
def Conflict.complies (c : Conflict) (disclosed : Bool) : Bool :=
  c.adequateMeasures && (!c.mustDisclose || disclosed)

/-! ## Art. 26: compensation from third parties -/

/-- What the client was told about the compensation (**Art. 26 Abs. 2 FIDLEG**:
«Die Information der Kundinnen und Kunden muss Art und Umfang der Entschädigung
beinhalten …»). -/
inductive Disclosure where
  | none
  /-- The amount itself. -/
  | amount (a : CHF)
  /-- «Ist die Höhe des Betrags vorgängig nicht feststellbar, so informiert der
  Finanzdienstleister seine Kundinnen und Kunden über die
  Berechnungsparameter und die Bandbreiten.» The upper end of the range. -/
  | range (low high : CHF)
  deriving DecidableEq, Repr

/-- The information given and the client's response. -/
structure Information where
  disclosure : Disclosure
  /-- Art. 26 Abs. 1 Bst. a: «ausdrücklich». -/
  express : Bool
  /-- Art. 26 Abs. 2: «vor Erbringung der Finanzdienstleistung oder vor
  Vertragsabschluss» (Abs. 1 Bst. a: «vorgängig»). -/
  timely : Bool
  /-- Art. 26 Abs. 1 Bst. a: «und diese darauf verzichten». -/
  waiver : Bool
  deriving DecidableEq, Repr

/-- The most the client has validly waived: the disclosed scope, if the
information was express and timely and the client waived. `none`: no valid
waiver.

Reading adopted [FIDLEG Art. 26 Abs. 1 Bst. a; FIDLEG Art. 26 Abs. 2]: a waiver extends only to the scope («Umfang») disclosed, so
anything above the disclosed amount or the upper end of the range is not
covered. A range satisfies Abs. 2 only if the amount was «vorgängig nicht
feststellbar» (`determinable = false`); otherwise the amount itself must be
given. -/
def Information.waivedUpTo (i : Information) (determinable : Bool) : Option CHF :=
  if i.express && i.timely && i.waiver then
    match i.disclosure with
    | .none => none
    | .amount a => some a
    | .range _ high => if determinable then none else some high
  else none

/-- **Art. 26 Abs. 1 FIDLEG.** «Finanzdienstleister dürfen im Zusammenhang mit
der Erbringung von Finanzdienstleistungen Entschädigungen von Dritten nur
annehmen, wenn sie: a. die Kundinnen und Kunden vorgängig ausdrücklich über die
Entschädigung informiert haben und diese darauf verzichten; oder b. die
Entschädigung vollumfänglich an die Kundinnen und Kunden weitergeben.»

The amount the provider must pass on to the client: everything received beyond
what the client validly waived. -/
def mustPassOn (received : CHF) (i : Information) (determinable : Bool) : CHF :=
  match i.waivedUpTo determinable with
  | some cap => received - cap
  | none => received

/-- The provider complies with Art. 26 Abs. 1 if it passes on at least what
`mustPassOn` requires. -/
def complies (received passedOn : CHF) (i : Information) (determinable : Bool) : Bool :=
  decide (mustPassOn received i determinable ≤ passedOn)

/-- **Art. 26 Abs. 2 FIDLEG**, last sentence. «Auf Anfrage legen die
Finanzdienstleister die effektiv erhaltenen Beträge offen.» The amount to be
disclosed, if asked. -/
def disclosedOnRequest (received : CHF) (requested : Bool) : Option CHF :=
  if requested then some received else none

/-- **Art. 26 Abs. 3 FIDLEG.** «Als Entschädigung gelten Leistungen, die dem
Finanzdienstleister im Zusammenhang mit der Erbringung einer
Finanzdienstleistung von Dritten zufliessen, insbesondere Courtagen,
Kommissionen, Provisionen, Rabatte oder sonstige vermögenswerte Vorteile.»
The total received is the sum of these items. -/
structure Benefits where
  brokerage : CHF := 0
  commissions : CHF := 0
  provisions : CHF := 0
  rebates : CHF := 0
  otherMonetaryBenefits : CHF := 0
  deriving Repr

def Benefits.total (b : Benefits) : CHF :=
  b.brokerage + b.commissions + b.provisions + b.rebates + b.otherMonetaryBenefits

/-! ## Consequences -/

/-- Passing on in full (Art. 26 Abs. 1 Bst. b) always complies, whatever was
disclosed. -/
theorem passOn_in_full (r : CHF) (i : Information) (d : Bool) : complies r r i d = true := by
  unfold complies mustPassOn
  split <;> simp <;> omega

/-- Without valid information and waiver, everything must be passed on. -/
theorem no_waiver_all (r : CHF) (i : Information) (d : Bool) (h : i.waiver = false) :
    mustPassOn r i d = r := by
  simp [mustPassOn, Information.waivedUpTo, h]

/-- Information given late or not expressly is worthless, even with a waiver. -/
theorem late_information_all (r : CHF) (i : Information) (d : Bool)
    (h : i.timely = false ∨ i.express = false) : mustPassOn r i d = r := by
  rcases h with h | h <;> simp [mustPassOn, Information.waivedUpTo, h]

/-- Never more than received has to be passed on. -/
theorem mustPassOn_le (r : CHF) (i : Information) (d : Bool) : mustPassOn r i d ≤ r := by
  unfold mustPassOn; split <;> omega

/-- **Monotonicity.** More compensation received means at least as much to pass
on. -/
theorem mustPassOn_mono (r r' : CHF) (i : Information) (d : Bool) (h : r ≤ r') :
    mustPassOn r i d ≤ mustPassOn r' i d := by
  unfold mustPassOn; split <;> omega

/-- **Monotonicity.** A wider disclosed range leaves less to pass on. -/
theorem range_mono (r lo hi hi' : CHF) (e t w : Bool) (h : hi ≤ hi') :
    mustPassOn r ⟨.range lo hi', e, t, w⟩ false ≤ mustPassOn r ⟨.range lo hi, e, t, w⟩ false := by
  cases e <;> cases t <;> cases w <;> simp [mustPassOn, Information.waivedUpTo] <;> omega

/-- Within the disclosed amount, a valid waiver allows keeping everything. -/
theorem keep_within_disclosed (r a : CHF) (d : Bool) (h : r ≤ a) :
    mustPassOn r ⟨.amount a, true, true, true⟩ d = 0 := by
  simp [mustPassOn, Information.waivedUpTo]; omega

/-- **Finding.** Where the amount could be determined beforehand, disclosing
only a range does not satisfy Art. 26 Abs. 2: the waiver is ineffective. -/
theorem range_insufficient_if_determinable (r lo hi : CHF) :
    mustPassOn r ⟨.range lo hi, true, true, true⟩ true = r := by
  simp [mustPassOn, Information.waivedUpTo]

/-- **Finding.** Art. 20 Abs. 1 frees dealings with institutional clients from
the conduct rules of chapter 2, but not from Art. 26 (chapter 3): even where
no conduct duty is owed, a provider without a waiver must pass on all
compensation. -/
theorem institutional_still_bound (s : Service) (kid w : Bool) (r : CHF) (i : Information)
    (d : Bool) (h : i.waiver = false) :
    (duties .institutional s kid w).inform = false ∧ mustPassOn r i d = r := by
  exact ⟨by simp [duties], no_waiver_all r i d h⟩

/-- Disclosure of a conflict is needed exactly when a disadvantage remains;
where it is excluded, adequate measures alone comply. -/
theorem conflict_measures_suffice (c : Conflict) (h : c.disadvantageExcluded = true)
    (hm : c.adequateMeasures = true) : c.complies false = true := by
  simp [Conflict.complies, Conflict.mustDisclose, h, hm]

/-- Disclosure never cures missing measures (reading adopted). -/
theorem conflict_disclosure_not_enough (c : Conflict) (b : Bool)
    (hm : c.adequateMeasures = false) : c.complies b = false := by
  simp [Conflict.complies, hm]

/-! ## Worked cases (invented parties) -/

-- Bank A receives CHF 1 200 in commissions and CHF 300 in rebates from Company B
-- for products placed with Client X.
#guard ({ commissions := 1200, rebates := 300 } : Benefits).total == 1500
-- Client X was told in advance and expressly of a range of 0.5–1 % of the
-- invested CHF 100 000 (CHF 500–1 000), the amount not being determinable, and
-- waived. Bank A keeps CHF 1 000 and must pass on CHF 500.
#guard mustPassOn 1500 ⟨.range 500 1000, true, true, true⟩ false == 500
#guard complies 1500 500 ⟨.range 500 1000, true, true, true⟩ false
#guard !complies 1500 0 ⟨.range 500 1000, true, true, true⟩ false
-- Told only after the trade: everything goes to Client X.
#guard mustPassOn 1500 ⟨.range 500 1000, true, false, true⟩ false == 1500
-- Client X asks for the actual amounts.
#guard disclosedOnRequest 1500 true == some 1500

/-- Every provision formalized in this module is in force in the generated
structure of FIDLEG. -/
theorem payments_provisions_in_force :
    Gen.FIDLEG.act.allInForce
      [("20", "1"), ("25", "1"), ("25", "2"), ("25", "3"), ("26", "1"), ("26", "1/a"),
       ("26", "1/b"), ("26", "2"), ("26", "3")] = true := by
  decide +kernel

end SwissLaw.FIDLEG.Payments
