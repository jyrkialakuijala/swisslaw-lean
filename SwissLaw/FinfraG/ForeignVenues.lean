import SwissLaw.Basic
import SwissLaw.Gen.FinfraG
import SwissLaw.Gen.Upcoming2029.FinfraG

/-!
# Recognition of foreign trading venues — FinfraG Art. 41–41c, before and after 2029

ROADMAP 60. Two recognitions:

* **Art. 41**: a foreign venue needs FINMA's recognition before giving Swiss
  supervised participants direct access. In both texts.
* **Art. 41a–41c**: a foreign venue on which shares of Swiss companies listed
  or traded in Switzerland are traded needs recognition, and is refused it if
  its seat is in a jurisdiction on the Federal Council's list. The text in
  force from 1 January 2029 no longer contains these articles; the
  generated structure of that text is used to prove it.

The date decides which rules apply: `rulesOn`.
-/

namespace SwissLaw.FinfraG.ForeignVenues

open SwissLaw

/-- The day from which the 2029 text applies. -/
def lapse : Date := ⟨2029, 1, 1⟩

/-- A foreign trading venue. -/
structure Venue where
  /-- **Art. 41 Abs. 1.** It gives FINMA-supervised Swiss participants direct
  access. -/
  directAccessForSwiss : Bool
  /-- **Art. 41a Abs. 1 Bst. a–b.** Shares of Swiss companies that are listed on
  a Swiss exchange or traded on a Swiss venue are traded on it. -/
  tradesSwissShares : Bool
  /-- **Art. 41a Abs. 2.** Grandfathering for a foreign exchange: Bst. a, the
  issuer's express consent before 30 November 2018; Bst. b, listed or admitted
  before that date; Bst. c, the issuer took on the listing duties there. -/
  consentBefore2018 : Bool
  listedBefore2018 : Bool
  issuerDuties : Bool
  isExchange : Bool
  deriving Repr

/-- **Art. 41a Abs. 2.** The three letters joined by «und»: all are needed. -/
def Venue.grandfathered (v : Venue) : Bool :=
  v.isExchange && v.consentBefore2018 && v.listedBefore2018 && v.issuerDuties

/-- **Art. 41 Abs. 1.** -/
def needsAccessRecognition (v : Venue) : Bool := v.directAccessForSwiss

/-- **Art. 41a Abs. 1–2.** -/
def needsShareRecognition (v : Venue) : Bool := v.tradesSwissShares && !v.grandfathered

/-- The recognitions a venue needs on a day: Art. 41 always, Art. 41a until
the lapse. -/
def recognitionsNeeded (on : Date) (v : Venue) : List String :=
  (if needsAccessRecognition v then ["41"] else []) ++
    (if decide (on < lapse) && needsShareRecognition v then ["41a"] else [])

/-- **Art. 41b Abs. 1 and 41a Abs. 3.** Recognition under Art. 41a requires
adequate regulation and a seat outside the listed jurisdictions, and lapses
when the seat is in one. -/
def shareRecognitionGranted (adequate listedJurisdiction : Bool) : Bool :=
  adequate && !listedJurisdiction

/-! ## Consequences -/

/-- A venue trading Swiss shares without giving Swiss participants direct
access needs a recognition in 2028 and none in 2029. -/
theorem lapse_effect :
    let v : Venue := ⟨false, true, false, false, false, true⟩
    recognitionsNeeded ⟨2028, 12, 31⟩ v = ["41a"] ∧ recognitionsNeeded ⟨2029, 1, 1⟩ v = [] := by
  decide +kernel

/-- Grandfathering needs all three letters: a listing before 2018 without the
issuer's consent is not enough. -/
theorem grandfathering_conjunctive :
    needsShareRecognition ⟨false, true, false, true, true, true⟩ = true ∧
    needsShareRecognition ⟨false, true, true, true, true, true⟩ = false := by decide

/-- Only exchanges can be grandfathered (Art. 41a Abs. 2: «eine ausländische
Börse»); a foreign multilateral trading facility cannot. -/
theorem mtf_not_grandfathered (v : Venue) (h : v.isExchange = false) :
    v.grandfathered = false := by simp [Venue.grandfathered, h]

/-- Art. 41 survives unchanged in scope after the lapse. -/
theorem access_unchanged (v : Venue) (d : Date) (h : v.directAccessForSwiss = true) :
    "41" ∈ recognitionsNeeded d v := by
  simp [recognitionsNeeded, needsAccessRecognition, h]

/-- Art. 41–41c are in force now; Art. 41 alone remains in the 2029 text. -/
theorem foreign_venues_provisions :
    SwissLaw.Gen.FinfraG.act.allInForce
      [("41", "1"), ("41a", "1"), ("41a", "2"), ("41a", "3"), ("41b", "1"), ("41c", "2")] = true ∧
    SwissLaw.Gen.Upcoming2029.FinfraG.act.allInForce [("41", "1")] = true ∧
    SwissLaw.Gen.Upcoming2029.FinfraG.act.allInForce [("41a", "1")] = false ∧
    SwissLaw.Gen.Upcoming2029.FinfraG.act.allInForce [("41b", "1")] = false ∧
    SwissLaw.Gen.Upcoming2029.FinfraG.act.allInForce [("41c", "2")] = false := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> decide +kernel

end SwissLaw.FinfraG.ForeignVenues
