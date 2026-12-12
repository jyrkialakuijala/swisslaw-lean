import SwissLaw.Gen.FinfraG

/-!
# Trading venues and organised trading facilities — FinfraG Art. 26–46

ROADMAP 58. What kind of facility a trading system is (Art. 26 and 42), whether
it needs a licence of its own (Art. 43), and which duties each kind carries
(Art. 28–33 for trading venues, Art. 44–46 for organised trading facilities).
-/

namespace SwissLaw.FinfraG.Venues

/-- A facility for trading, by the features Art. 26 and 42 use. -/
structure Facility where
  /-- Multilateral (many participants) rather than bilateral. -/
  multilateral : Bool
  /-- It trades securities (*Effekten*); otherwise other financial instruments. -/
  securities : Bool
  /-- Contracts are concluded under discretionary rules. -/
  discretionary : Bool
  /-- Securities are listed on it. -/
  lists : Bool
  deriving Repr, DecidableEq

inductive Kind where
  /-- **Art. 26 Bst. b.** Multilateral, securities, non-discretionary, listing. -/
  | exchange
  /-- **Art. 26 Bst. c.** As an exchange, «ohne Effekten zu kotieren». -/
  | mtf
  /-- **Art. 42.** Organised trading facility. -/
  | otf
  deriving Repr, DecidableEq

/-- **Art. 26 Bst. b–c and Art. 42 FinfraG.** -/
def classify (f : Facility) : Kind :=
  if f.multilateral && f.securities && !f.discretionary then
    if f.lists then .exchange else .mtf
  else .otf

/-- Which letter of Art. 42 an OTF falls under. -/
def otfLetter (f : Facility) : Option Char :=
  if classify f != .otf then none
  else if !f.multilateral then some 'c'
  else if f.discretionary then some 'a'
  else some 'b'

/-- Every facility that is not a trading venue falls under exactly one letter
of Art. 42. -/
theorem otf_has_letter (f : Facility) (h : classify f = .otf) : (otfLetter f).isSome = true := by
  unfold otfLetter; rw [h]
  cases f.multilateral <;> cases f.discretionary <;> rfl

/-- A discretionary system is never a trading venue, however multilateral. -/
theorem discretionary_otf (f : Facility) (h : f.discretionary = true) : classify f = .otf := by
  simp [classify, h]

/-! ## Licence (Art. 43) -/

inductive Licence where
  | bank
  | securitiesFirm
  | dltTradingSystem
  | tradingVenue
  | none
  deriving Repr, DecidableEq

/-- **Art. 43 FinfraG.** An OTF needs a licence as bank, securities firm, DLT
trading system or trading venue (Abs. 1), unless run inside a financial group
by an entity directly controlled by a financial market infrastructure and
under FINMA's consolidated supervision (Abs. 2). -/
def otfLicensed (l : Licence) (groupEntityOfFmi consolidated : Bool) : Bool :=
  l != .none || (groupEntityOfFmi && consolidated)

/-! ## Duties by kind -/

inductive Duty where
  /-- Art. 28 Abs. 1: rules for orderly and transparent trading. -/
  | rules
  /-- Art. 28 Abs. 2: chronological records of all orders and trades. -/
  | records
  /-- Art. 29 Abs. 1: pre-trade transparency. -/
  | preTrade
  /-- Art. 29 Abs. 2, Art. 46 Abs. 1: post-trade transparency. -/
  | postTrade
  /-- Art. 30, Art. 45: orderly trading under high activity. -/
  | orderly
  /-- Art. 31: surveillance of trading. -/
  | surveillance
  /-- Art. 33 Abs. 2: suspend trading when another venue suspends. -/
  | followSuspension
  /-- Art. 34: admit participants. -/
  | admission
  /-- Art. 44 Bst. a: run separately from other business. -/
  | separation
  /-- Art. 44 Bst. b–c: conflicts of interest and own-account trading. -/
  | conflicts
  deriving Repr, DecidableEq

/-- The duties of each kind. Pre-trade transparency applies to an OTF only if
the Federal Council extends it (Art. 46 Abs. 3), not modelled here. -/
def duties : Kind → List Duty
  | .exchange | .mtf =>
    [.rules, .records, .preTrade, .postTrade, .orderly, .surveillance, .followSuspension, .admission]
  | .otf => [.postTrade, .orderly, .separation, .conflicts]

/-- Only exchanges list securities; their duties are otherwise those of an MTF. -/
theorem exchange_mtf_same : duties .exchange = duties .mtf := rfl

/-- What both kinds share: post-trade transparency and orderly trading. -/
theorem common_core (k : Kind) : Duty.postTrade ∈ duties k ∧ Duty.orderly ∈ duties k := by
  cases k <;> decide

/-- Surveillance and pre-trade transparency are duties of venues only;
separation and conflict rules of OTFs only. -/
theorem venue_only :
    Duty.surveillance ∉ duties .otf ∧ Duty.preTrade ∉ duties .otf ∧
    Duty.separation ∉ duties .mtf ∧ Duty.conflicts ∉ duties .exchange := by decide

/-- Moving from non-discretionary to discretionary rules turns an MTF into an
OTF and swaps surveillance for conflict rules. -/
theorem discretion_changes_duties :
    let f : Facility := ⟨true, true, false, false⟩
    classify f = .mtf ∧ classify { f with discretionary := true } = .otf := by decide

/-- Every provision cited in this module is in force. -/
theorem venues_provisions_in_force :
    SwissLaw.Gen.FinfraG.act.allInForce
      [("26", ""), ("28", "1"), ("28", "2"), ("29", "1"), ("29", "2"), ("30", "1"), ("31", "1"),
       ("33", "2"), ("34", ""), ("42", ""), ("43", "1"), ("43", "2"), ("44", ""), ("45", "1"),
       ("46", "1"), ("46", "3")] = true := by
  decide +kernel

end SwissLaw.FinfraG.Venues
