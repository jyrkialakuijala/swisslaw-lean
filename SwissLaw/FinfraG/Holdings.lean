import SwissLaw.Money
import SwissLaw.Gen.FinfraG

/-!
# Offenlegung von Beteiligungen und Angebotspflicht — Art. 120, 125, 135, 136 und 163 FinfraG

Source: Bundesgesetz über die Finanzmarktinfrastrukturen und das Marktverhalten
im Effekten- und Derivatehandel (Finanzmarktinfrastrukturgesetz, FinfraG) vom
19. Juni 2015, SR 958.1, version of 1 February 2024.

When a change in a holding of voting rights must be disclosed (Art. 120), and
when acquiring shares obliges the acquirer to make an offer for all listed
equity securities of the target (Art. 135), with the opting-up and opting-out
clauses of the articles of association (Art. 125 Abs. 3–4, Art. 135 Abs. 1).

## Exact fractions

A holding is a pair of natural numbers: the voting rights held and the total
voting rights of the company. Thresholds are measured in units of 1/30000 of the
voting rights, so that every threshold of Art. 120 and Art. 135, including
33⅓ % (= 10000/30000) and 66⅔ % (= 20000/30000), is an exact natural number. A
holding is compared with a threshold by cross-multiplication; nothing is
rounded. Basis points (`SwissLaw.Money`) cannot express 33⅓ % exactly, which is
why they are not used here.

Whether the Takeover Board grants an exemption (Art. 136 Abs. 1), and whether
an opting-out adopted after listing disadvantages the shareholders (Art. 125
Abs. 4), are assessments the caller supplies.
-/

namespace SwissLaw.FinfraG.Holdings

/-! ## Holdings and thresholds -/

/-- The denominator of the unit in which thresholds are measured. -/
def unit : Nat := 30000

/-- A holding: `votes` of `total` voting rights. **Art. 120 Abs. 1 FinfraG**
counts voting rights «ob ausübbar oder nicht»; `votes` therefore includes
voting rights that cannot be exercised. -/
structure Stake where
  votes : Nat
  total : Nat
  deriving Repr, DecidableEq

/-- **Art. 120 Abs. 1 FinfraG.** «… den Grenzwert von 3, 5, 10, 15, 20, 25,
33⅓, 50 oder 66⅔ Prozent der Stimmrechte, ob ausübbar oder nicht, erreicht,
unter- oder überschreitet …»

The thresholds as exact fractions `(numerator, denominator)` of the voting
rights. -/
def thresholdFractions : List (Nat × Nat) :=
  [(3, 100), (5, 100), (10, 100), (15, 100), (20, 100), (25, 100), (1, 3), (1, 2), (2, 3)]

/-- The same thresholds in units of 1/30000 of the voting rights. -/
def thresholds : List Nat := [900, 1500, 3000, 4500, 6000, 7500, 10000, 15000, 20000]

/-- Where a holding stands relative to one threshold. -/
inductive Position where
  | below
  | at
  | above
  deriving DecidableEq, Repr

/-- The position of the holding `s` relative to the threshold `t` (in units
of 1/30000): `s.votes / s.total` compared with `t / 30000`, by
cross-multiplication. -/
def Stake.position (s : Stake) (t : Nat) : Position :=
  if unit * s.votes < t * s.total then .below
  else if unit * s.votes = t * s.total then .at
  else .above

/-- The holding is at least `t` («erreicht»). -/
def Stake.reaches (s : Stake) (t : Nat) : Bool := decide (t * s.total ≤ unit * s.votes)

/-- The holding is more than `t` («überschreitet»). -/
def Stake.exceeds (s : Stake) (t : Nat) : Bool := decide (t * s.total < unit * s.votes)

/-! ## Disclosure (Art. 120) -/

/-- **Art. 120 Abs. 1 FinfraG.** Whoever acquires or disposes of shares or
rights «und dadurch den Grenzwert … erreicht, unter- oder überschreitet, muss
dies der Gesellschaft und den Börsen, an denen die Beteiligungspapiere kotiert
sind, melden.»

Reading adopted [FinfraG Art. 120 Abs. 1]: a notification is due when, for some threshold, the position
of the holding (below, at, above) differs before and after the change. This
covers the three verbs: *erreicht* (to exactly the threshold), *überschreitet*
(to above it, including from exactly at it) and *unterschreitet* (to below
it). It also covers a fall from above to exactly the threshold, which is
literally reaching it from above. -/
def notifiable (before after : Stake) : Bool :=
  thresholds.any fun t => before.position t != after.position t

/-- The narrower reading: a notification is due only when the set of
thresholds that are reached (holding ≥ threshold) changes. Under this reading a
move from exactly 5 % to 5.1 % is not notified; see
`exceeding_from_exact_threshold` below. -/
def crossesReached (before after : Stake) : Bool :=
  thresholds.any fun t => before.reaches t != after.reaches t

/-- **Art. 120 Abs. 2 FinfraG.** «Dieser Meldepflicht unterstehen
Finanzintermediäre nicht, die für Rechnung Dritter Aktien oder Erwerbs- oder
Veräusserungsrechte erwerben oder veräussern.»

**Art. 120 Abs. 4 Bst. d FinfraG.** Equivalent to acquisition or disposal are
«Veränderungen des Gesellschaftskapitals»: a change of `total` alone, with
`votes` unchanged, can therefore oblige the holder to notify (a *passive*
crossing).

`forThirdParties`: the person is a financial intermediary acting for the
account of third parties. -/
def dutyToNotify (forThirdParties : Bool) (before after : Stake) : Bool :=
  !forThirdParties && notifiable before after

/-! ### Consequences -/

/-- The thresholds in units of 1/30000 are exactly the fractions of
Art. 120: every fraction divides evenly, so 33⅓ % and 66⅔ % are exact. -/
theorem thresholds_exact :
    thresholdFractions.map (fun p => p.1 * unit / p.2) = thresholds ∧
    thresholdFractions.all (fun p => p.1 * unit % p.2 == 0) = true := by decide

/-- The thresholds are strictly increasing. -/
theorem thresholds_strictly_increasing : thresholds.Pairwise (· < ·) := by decide

/-- There are nine thresholds, all strictly between 0 and 100 %. -/
theorem thresholds_bounds :
    thresholds.length = 9 ∧ thresholds.all (fun t => 0 < t && t < unit) = true := by decide

/-- A crossing is detected symmetrically: a change from `a` to `b` is
notifiable exactly when the change from `b` to `a` is. Acquisitions and
disposals are treated alike. -/
theorem notifiable_symm (a b : Stake) : notifiable a b = notifiable b a := by
  unfold notifiable
  congr 1
  funext t
  exact bne_comm

/-- The narrower reading is symmetric too. -/
theorem crossesReached_symm (a b : Stake) : crossesReached a b = crossesReached b a := by
  unfold crossesReached
  congr 1
  funext t
  exact bne_comm

/-- Whether a holding reaches a threshold is read off its position. -/
theorem reaches_iff_position (s : Stake) (t : Nat) :
    s.reaches t = (s.position t != .below) := by
  unfold Stake.reaches Stake.position
  by_cases h1 : unit * s.votes < t * s.total
  · have : ¬ (t * s.total ≤ unit * s.votes) := by omega
    simp [h1, this]
  · have : t * s.total ≤ unit * s.votes := by omega
    by_cases h2 : unit * s.votes = t * s.total <;> simp [h1, h2, this]

/-- Every change caught by the narrower reading is caught by the reading
adopted. -/
theorem crossesReached_imp_notifiable (a b : Stake) (h : crossesReached a b = true) :
    notifiable a b = true := by
  unfold crossesReached at h
  unfold notifiable
  rw [List.any_eq_true] at *
  obtain ⟨t, ht, hne⟩ := h
  refine ⟨t, ht, ?_⟩
  rw [reaches_iff_position, reaches_iff_position] at hne
  revert hne
  cases a.position t <;> cases b.position t <;> decide

/-- No change, no notification. -/
theorem not_notifiable_self (s : Stake) : notifiable s s = false := by
  simp [notifiable]

theorem exceeds_iff (s : Stake) (t : Nat) : s.exceeds t = true ↔ t * s.total < unit * s.votes := by
  simp [Stake.exceeds]

/-- A holding is above a threshold exactly when it exceeds it. -/
theorem position_above_iff (s : Stake) (t : Nat) :
    s.position t = .above ↔ t * s.total < unit * s.votes := by
  unfold Stake.position
  by_cases h1 : unit * s.votes < t * s.total
  · have : ¬ (t * s.total < unit * s.votes) := by omega
    simp [h1, this]
  · by_cases h2 : unit * s.votes = t * s.total
    · simp [h2]
    · have : t * s.total < unit * s.votes := by omega
      simp [h1, h2, this]

/-- Reaching a threshold means reaching every lower one. -/
theorem reaches_lower (s : Stake) {t t' : Nat} (h : t ≤ t') (hr : s.reaches t' = true) :
    s.reaches t = true := by
  unfold Stake.reaches at *
  simp only [decide_eq_true_eq] at *
  exact Nat.le_trans (Nat.mul_le_mul_right _ h) hr

/-- The position depends only on the fraction of voting rights held, not on
the number of shares: scaling votes and total by the same factor changes
nothing. -/
theorem position_scale (s : Stake) (t k : Nat) (hk : 0 < k) :
    (Stake.mk (k * s.votes) (k * s.total)).position t = s.position t := by
  unfold Stake.position
  simp only
  have e1 : unit * (k * s.votes) = k * (unit * s.votes) := by
    rw [Nat.mul_left_comm]
  have e2 : t * (k * s.total) = k * (t * s.total) := by
    rw [Nat.mul_left_comm]
  rw [e1, e2]
  have hlt : k * (unit * s.votes) < k * (t * s.total) ↔ unit * s.votes < t * s.total :=
    Nat.mul_lt_mul_left hk
  have heq : k * (unit * s.votes) = k * (t * s.total) ↔ unit * s.votes = t * s.total :=
    ⟨Nat.eq_of_mul_eq_mul_left hk, fun h => by rw [h]⟩
  simp only [hlt, heq]

/-- Finding (ambiguity of «erreicht, … überschreitet»): a holder at exactly
5 % who buys up to 5.1 % *exceeds* 5 %, so the reading adopted requires a
notification, although the set of thresholds reached is unchanged. Both
readings are symmetric, so the same holds for the sale back from 5.1 % to
exactly 5 %. -/
theorem exceeding_from_exact_threshold :
    notifiable ⟨50, 1000⟩ ⟨51, 1000⟩ = true ∧ crossesReached ⟨50, 1000⟩ ⟨51, 1000⟩ = false ∧
    notifiable ⟨51, 1000⟩ ⟨50, 1000⟩ = true := by decide

/-- Company B issues new shares; Shareholder X keeps 10 votes, but the total
rises from 100 to 101: X falls below 10 % without any transaction of its own and
must notify (Art. 120 Abs. 4 Bst. d). -/
example : dutyToNotify false ⟨10, 100⟩ ⟨10, 101⟩ = true := by decide

/-- 33⅓ % is exact: 1 of 3 votes is *at* the threshold, not above it. -/
example : (Stake.mk 1 3).position 10000 = .at := by decide

/-- 2 999 999 of 9 000 000 votes is just below 33⅓ %; 3 000 001 is just above. -/
example : (Stake.mk 2999999 9000000).position 10000 = .below ∧
    (Stake.mk 3000001 9000000).position 10000 = .above := by decide

/-- A move within one band (4 % to 4.9 %) needs no notification. -/
example : notifiable ⟨40, 1000⟩ ⟨49, 1000⟩ = false := by decide

/-- A financial intermediary trading for clients' account crosses 5 % but is
not obliged (Art. 120 Abs. 2). -/
example : dutyToNotify true ⟨40, 1000⟩ ⟨60, 1000⟩ = false := by decide

/-! ## Mandatory offer (Art. 135) -/

/-- The statutory threshold of **Art. 135 Abs. 1 FinfraG**, 33⅓ %. -/
def statutoryOfferThreshold : Nat := 10000

/-- The ceiling for an opting-up, 49 %: «Die Zielgesellschaften können in
ihren Statuten den Grenzwert bis auf 49 Prozent der Stimmrechte anheben.» -/
def maxOptingUp : Nat := 14700

/-- The clause on the offer duty in the articles of association. -/
inductive Articles where
  /-- No clause: the statutory threshold applies. -/
  | statutory
  /-- **Art. 135 Abs. 1 Satz 2 FinfraG** (*Opting-up*), with the raised
  threshold in units of 1/30000. -/
  | optingUp (threshold : Nat)
  /-- **Art. 125 Abs. 3 FinfraG** (*Opting-out*): «Die Gesellschaften können
  vor der Kotierung ihrer Beteiligungspapiere gemäss Absatz 1 in ihren Statuten
  festlegen, dass ein Übernehmer nicht zu einem öffentlichen Kaufangebot nach
  den Artikeln 135 und 163 verpflichtet ist.»

  **Art. 125 Abs. 4 FinfraG**: «Eine Gesellschaft kann jederzeit eine
  Bestimmung gemäss Absatz 3 in ihre Statuten aufnehmen, sofern dies nicht eine
  Benachteiligung der Aktionärinnen und Aktionäre im Sinne von Artikel 706 OR
  bewirkt.»

  `beforeListing`: adopted before listing. `noDisadvantage`: *assessment*
  under Abs. 4. -/
  | optingOut (beforeListing : Bool) (noDisadvantage : Bool)
  deriving Repr

/-- Is the opting-out clause effective? -/
def Articles.validOptingOut : Articles → Bool
  | .optingOut before noDis => before || noDis
  | _ => false

/-- The threshold of the offer duty, or `none` if there is none.

`legacy`: **Art. 163 Abs. 1 FinfraG** «Wer am 1. Februar 1997 … über
Beteiligungspapiere verfügte, die ihm die Kontrolle über mehr als 33⅓ Prozent,
aber weniger als 50 Prozent der Stimmrechte einer Zielgesellschaft verliehen,
muss ein Angebot … unterbreiten, wenn er Beteiligungspapiere erwirbt und damit
den Grenzwert von 50 Prozent der Stimmrechte überschreitet.»

Reading adopted [FinfraG Art. 135 Abs. 1]: an opting-up to a value outside (33⅓ %, 49 %] — «anheben»
permits only raising, and only up to 49 % — is without effect and the
statutory threshold applies; likewise an opting-out that does not meet
Art. 125 Abs. 3 or 4. An opting-out covers Art. 163 too (Art. 125 Abs. 3:
«nach den Artikeln 135 und 163»); an opting-up does not change the 50 % of
Art. 163. -/
def Articles.offerThreshold (a : Articles) (legacy : Bool) : Option Nat :=
  if a.validOptingOut then none
  else if legacy then some 15000
  else match a with
    | .optingUp t => if statutoryOfferThreshold < t ∧ t ≤ maxOptingUp then some t
                     else some statutoryOfferThreshold
    | _ => some statutoryOfferThreshold

/-- How the holding came to cross the threshold. -/
inductive Cause where
  /-- Acquisition, «Wer … Beteiligungspapiere erwirbt» (Art. 135 Abs. 1). -/
  | acquisition
  /-- **Art. 136 Abs. 1 Bst. b FinfraG**: «die Überschreitung aus einer
  Verringerung der Gesamtzahl der Stimmrechte der Gesellschaft resultiert». -/
  | votesReduction
  /-- **Art. 136 Abs. 2 FinfraG**: «Die Angebotspflicht entfällt, wenn die
  Stimmrechte durch Schenkung, Erbgang, Erbteilung, eheliches Güterrecht oder
  Zwangsvollstreckung erworben werden.» -/
  | giftInheritanceOrEnforcement
  deriving DecidableEq, Repr

/-- **Art. 135 Abs. 1 FinfraG.** «Wer direkt, indirekt oder in gemeinsamer
Absprache mit Dritten Beteiligungspapiere erwirbt und damit zusammen mit den
Papieren, die er bereits besitzt, den Grenzwert von 33⅓ Prozent der
Stimmrechte einer Zielgesellschaft, ob ausübbar oder nicht, überschreitet, muss
ein Angebot unterbreiten für alle kotierten Beteiligungspapiere der
Gesellschaft.»

**Art. 136 Abs. 1 FinfraG.** «Die Übernahmekommission kann in berechtigten
Fällen Ausnahmen von der Angebotspflicht gewähren …». `exemptionGranted` is
the Board's decision, an input.

«überschreitet»: strictly more than the threshold; the holding must not have
exceeded it before.

Reading adopted [FinfraG Art. 135 Abs. 1; FinfraG Art. 136 Abs. 1 Bst. b]: Art. 135 speaks of acquisition only, yet Art. 136 Abs. 1
Bst. b lets the Board exempt a crossing caused by a reduction of the total
voting rights, which presupposes that such a crossing can trigger the duty. A
passive crossing is therefore treated like an acquisition, open to exemption. -/
def mustOffer (a : Articles) (legacy : Bool) (cause : Cause) (exemptionGranted : Bool)
    (before after : Stake) : Bool :=
  match a.offerThreshold legacy with
  | none => false
  | some t =>
    cause != .giftInheritanceOrEnforcement && !exemptionGranted &&
      !before.exceeds t && after.exceeds t

/-- **Art. 135 Abs. 2 FinfraG.** «Der Preis des Angebots muss mindestens gleich
hoch sein wie der höhere der folgenden Beträge: a. der Börsenkurs; b. der
höchste Preis, den der Anbieter in den zwölf letzten Monaten für
Beteiligungspapiere der Zielgesellschaft bezahlt hat.» Prices in any unit
(e.g. Rappen per share). -/
def minOfferPrice (marketPrice highestPaid12m : Nat) : Nat := max marketPrice highestPaid12m

/-! ### Consequences -/

/-- The 49 % ceiling of an opting-up lies strictly between 33⅓ % and 50 %,
and 33⅓ % is one of the disclosure thresholds. -/
theorem offer_threshold_relations :
    statutoryOfferThreshold < maxOptingUp ∧ maxOptingUp < 15000 ∧
    statutoryOfferThreshold * 3 = unit ∧ maxOptingUp * 100 = 49 * unit ∧
    statutoryOfferThreshold ∈ thresholds := by decide

/-- Without the legacy rule, every effective threshold lies in [33⅓ %, 49 %]:
an opting-up can raise the threshold but never lower it, and never to 50 %. -/
theorem offerThreshold_bounds (a : Articles) (t : Nat) (h : a.offerThreshold false = some t) :
    statutoryOfferThreshold ≤ t ∧ t ≤ maxOptingUp := by
  unfold Articles.offerThreshold at h
  cases hv : a.validOptingOut <;> simp [hv] at h
  cases a with
  | optingUp u =>
    simp only at h
    split at h <;> simp_all [statutoryOfferThreshold, maxOptingUp] <;> omega
  | _ => simp_all [statutoryOfferThreshold, maxOptingUp] <;> omega

/-- An effective opting-out excludes every offer duty, under Art. 135 and 163. -/
theorem optingOut_no_offer (b n legacy : Bool) (c : Cause) (e : Bool) (x y : Stake)
    (h : (Articles.optingOut b n).validOptingOut = true) :
    mustOffer (.optingOut b n) legacy c e x y = false := by
  simp [mustOffer, Articles.offerThreshold, h]

/-- Unless the company has opted out, an acquirer starting at or below 33⅓ %
who ends above 50 % must make an offer: no articles can raise the threshold
that far. -/
theorem majority_triggers (a : Articles) (x y : Stake) (ha : a.validOptingOut = false)
    (hx : x.exceeds statutoryOfferThreshold = false) (hy : y.exceeds 15000 = true) :
    mustOffer a false .acquisition false x y = true := by
  cases h : a.offerThreshold false with
  | none =>
    cases a <;> simp [Articles.offerThreshold, ha] at h
    split at h <;> simp at h
  | some t =>
    have hb := offerThreshold_bounds a t h
    simp only [statutoryOfferThreshold, maxOptingUp] at hb
    have hx' : ¬ (statutoryOfferThreshold * x.total < unit * x.votes) := by
      rw [← exceeds_iff]; simp [hx]
    have hy' := (exceeds_iff y 15000).1 hy
    simp only [statutoryOfferThreshold] at hx'
    have h1 : 10000 * x.total ≤ t * x.total := Nat.mul_le_mul_right _ hb.1
    have h2 : t * y.total ≤ 15000 * y.total := Nat.mul_le_mul_right _ (by omega)
    have g1 : x.exceeds t = false := by
      cases e : x.exceeds t
      · rfl
      · rw [exceeds_iff] at e; omega
    have g2 : y.exceeds t = true := (exceeds_iff y t).2 (by omega)
    simp [mustOffer, h, g1, g2]

/-- The offer price is never below the market price nor below what the
offeror paid in the last twelve months. -/
theorem minOfferPrice_ge (m p : Nat) : m ≤ minOfferPrice m p ∧ p ≤ minOfferPrice m p := by
  unfold minOfferPrice; omega

/-- Under the statutory threshold, every crossing that triggers the offer duty
also triggers a disclosure notification: 33⅓ % is a threshold of Art. 120. -/
theorem statutory_offer_is_disclosed (c : Cause) (e : Bool) (x y : Stake)
    (h : mustOffer .statutory false c e x y = true) : notifiable x y = true := by
  simp only [mustOffer, Articles.offerThreshold, Articles.validOptingOut,
    statutoryOfferThreshold] at h
  simp only [Bool.false_eq_true, ↓reduceIte, Bool.and_eq_true, Bool.not_eq_true'] at h
  obtain ⟨⟨_, hx⟩, hy⟩ := h
  have hx' : ¬ (10000 * x.total < unit * x.votes) := by
    rw [← exceeds_iff]; simp [hx]
  have hy' := (exceeds_iff y 10000).1 hy
  unfold notifiable
  rw [List.any_eq_true]
  refine ⟨10000, by decide, ?_⟩
  have px : x.position 10000 ≠ .above := fun c => hx' ((position_above_iff x 10000).1 c)
  have py : y.position 10000 = .above := (position_above_iff y 10000).2 hy'
  rw [py]
  revert px
  cases x.position 10000 <;> decide

/-- Finding: with an opting-up, the offer duty can arise without any
disclosure. Company B has raised the threshold to 45 %; Investor X goes from
40 % to 46 %. No threshold of Art. 120 lies between 40 % and 46 %, so nothing
is disclosed, yet X must make an offer. -/
theorem optingUp_offer_without_disclosure :
    mustOffer (.optingUp 13500) false .acquisition false ⟨40, 100⟩ ⟨46, 100⟩ = true ∧
    notifiable ⟨40, 100⟩ ⟨46, 100⟩ = false := by decide

/-- Finding: reaching exactly 33⅓ % must be disclosed («erreicht»), but does
not trigger the offer duty, which requires exceeding («überschreitet»). -/
theorem exact_third_disclosed_no_offer :
    notifiable ⟨1, 10⟩ ⟨1, 3⟩ = true ∧
    mustOffer .statutory false .acquisition false ⟨1, 10⟩ ⟨1, 3⟩ = false := by decide

/-- An opting-up below 33⅓ % has no effect: the statutory threshold applies. -/
example : (Articles.optingUp 9000).offerThreshold false = some 10000 := by decide

/-- An opting-up above 49 % has no effect either. -/
example : (Articles.optingUp 15000).offerThreshold false = some 10000 := by decide

/-- An opting-out adopted after listing that disadvantages the shareholders is
not effective. -/
example : mustOffer (.optingOut false false) false .acquisition false ⟨30, 100⟩ ⟨40, 100⟩ = true := by
  decide

/-- Heir Y inherits 40 %: no offer duty (Art. 136 Abs. 2). -/
example : mustOffer .statutory false .giftInheritanceOrEnforcement false ⟨0, 100⟩ ⟨40, 100⟩ = false := by
  decide

/-- Holder Z held 40 % on 1 February 1997 and buys up to 45 %: no duty under
Art. 163 until 50 % is exceeded. -/
example : mustOffer .statutory true .acquisition false ⟨40, 100⟩ ⟨45, 100⟩ = false ∧
    mustOffer .statutory true .acquisition false ⟨45, 100⟩ ⟨51, 100⟩ = true := by decide

/-- The offer price for a market price of 42 and a highest pre-acquisition
price of 45 is at least 45. -/
example : minOfferPrice 42 45 = 45 := by decide

/-- Every provision cited in this module is in force in the generated
structure of the FinfraG. -/
theorem holdings_provisions_in_force :
    Gen.FinfraG.act.allInForce
      [("120", "1"), ("120", "2"), ("120", "4/d"), ("125", "3"), ("125", "4"), ("135", "1"),
       ("135", "2"), ("135", "2/a"), ("135", "2/b"), ("136", "1"), ("136", "1/b"), ("136", "2"),
       ("163", "1")] = true := by decide +kernel

end SwissLaw.FinfraG.Holdings
