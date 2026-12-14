import SwissLaw.Gen.BV
import SwissLaw.Basic

/-!
# Übergangsbestimmungen — Art. 196–197 BV, the dated ones

The transitional provisions that set a date or a period, as executable deadlines
(ROADMAP 6). A deadline is either fixed in the text («bis Ende 2035») or runs
from an event the text names but does not date: the acceptance of an article
by people and cantons. The dates of those votes are inputs, given here from the
official results; they are not in the text and are not checked by it.

The articles of the transitional provisions are numbered in Ziffern, so paths
are `Z<n>/…`, as in `Gen.BV`.
-/

namespace SwissLaw.BV.Transitional

open SwissLaw

/-- What a deadline does. -/
inductive Kind
  /-- The provision, or a power, ends. -/
  | expires
  /-- A duty must be fulfilled by then. -/
  | dutyBy
  /-- A claim arises at the latest then. -/
  | claimBy
  deriving DecidableEq, Repr

/-- How the date of a deadline is fixed. -/
inductive When
  /-- A date in the text. -/
  | on (d : Date)
  /-- `months` after an event; `event` names it. -/
  | after (event : String) (months : Nat)
  /-- The beginning of the second calendar year after the event. -/
  | secondYearAfter (event : String)
  deriving DecidableEq, Repr

structure Deadline where
  art : String
  path : String
  subject : String
  kind : Kind
  due : When
  deriving DecidableEq, Repr

/-- The dated transitional provisions of the BV. -/
def deadlines : List Deadline := [
  /- «Bis zum 23. September 2000 werden keine Rahmen‑, Bau‑, Inbetriebnahme-
     oder Betriebsbewilligungen für neue Einrichtungen zur Erzeugung von
     Kernenergie erteilt.» -/
  ⟨"196", "Z4", "moratorium on new nuclear installations", .expires, .on ⟨2000, 9, 23⟩⟩,
  -- «Diese Übergangsbestimmung bleibt längstens bis zum 31. Dezember 2003 in Kraft.»
  ⟨"196", "Z6/2", "supply of bread grain", .expires, .on ⟨2003, 12, 31⟩⟩,
  -- «während längstens zehn Jahren ab Inkrafttreten der Verfassung»
  ⟨"196", "Z7", "cantonal needs test for restaurants", .expires, .after "BV in force" 120⟩,
  -- «Die Befugnis zur Erhebung der direkten Bundessteuer ist bis Ende 2035 befristet.»
  ⟨"196", "Z13", "power to levy the direct federal tax", .expires, .on ⟨2035, 12, 31⟩⟩,
  -- «Die Befugnis zur Erhebung der Mehrwertsteuer ist bis Ende 2035 befristet.»
  ⟨"196", "Z14/1", "power to levy value added tax", .expires, .on ⟨2035, 12, 31⟩⟩,
  -- «für die Dauer von fünf Jahren nach Annahme dieser Verfassungsbestimmung gentechnikfrei»
  ⟨"197", "Z7", "moratorium on genetically modified organisms in agriculture", .expires,
    .after "Art. 120 (moratorium)" 60⟩,
  -- «innert fünf Jahren seit Annahme von Artikel 121 Absätze 3–6 durch Volk und Stände»
  ⟨"197", "Z8", "legislation on expulsion of offenders", .dutyBy, .after "Art. 121 Abs. 3–6" 60⟩,
  -- «innerhalb eines Jahres nach Annahme von Artikel 95 Absatz 3 durch Volk und Stände»
  ⟨"197", "Z10", "ordinance on executive pay", .dutyBy, .after "Art. 95 Abs. 3" 12⟩,
  -- «innerhalb von drei Jahren nach dessen Annahme durch Volk und Stände»
  ⟨"197", "Z11/1", "renegotiation of treaties contrary to Art. 121a", .dutyBy,
    .after "Art. 121a" 36⟩,
  ⟨"197", "Z11/2", "interim ordinance on immigration", .dutyBy, .after "Art. 121a" 36⟩,
  -- «innert zweier Jahre nach dessen Annahme durch Volk und Stände»
  ⟨"197", "Z12", "legislation on the face-covering ban", .dutyBy, .after "Art. 10a" 24⟩,
  -- «innert drei Jahren seit Annahme von Artikel 118 Absatz 2 Buchstabe b»
  ⟨"197", "Z14", "legislation on tobacco advertising", .dutyBy, .after "Art. 118 Abs. 2 Bst. b" 36⟩,
  -- «spätestens mit Beginn des zweiten Kalenderjahres, das der Annahme dieser Bestimmung … folgt»
  ⟨"197", "Z16/2", "thirteenth old-age pension payment", .claimBy,
    .secondYearAfter "Art. 197 Ziff. 16"⟩
]

/-- The dates of the events the deadlines run from. «Datum des
Inkrafttretens: 1. Januar 2000» is in the text; the dates of the votes are from
the official results of the federal votes, an input to this module. -/
def events : List (String × Date) := [
  ("BV in force", ⟨2000, 1, 1⟩),
  ("Art. 120 (moratorium)", ⟨2005, 11, 27⟩),
  ("Art. 121 Abs. 3–6", ⟨2010, 11, 28⟩),
  ("Art. 95 Abs. 3", ⟨2013, 3, 3⟩),
  ("Art. 121a", ⟨2014, 2, 9⟩),
  ("Art. 10a", ⟨2021, 3, 7⟩),
  ("Art. 118 Abs. 2 Bst. b", ⟨2022, 2, 13⟩),
  ("Art. 197 Ziff. 16", ⟨2024, 3, 3⟩)
]

/-- The date of a deadline, given the dates of events. -/
def When.date (ev : List (String × Date)) : When → Option Date
  | .on d => some d
  | .after e m => (ev.lookup e).map (·.addMonths m)
  | .secondYearAfter e => (ev.lookup e).map fun d => ⟨d.year + 2, 1, 1⟩

def Deadline.date (d : Deadline) (ev : List (String × Date) := events) : Option Date :=
  d.due.date ev

/-- Every deadline has a date: no event is missing. -/
theorem all_dated : deadlines.all (fun d => (d.date).isSome) = true := by decide

/-- Every computed date is a date of the calendar. -/
theorem all_valid : deadlines.all (fun d => (d.date).all Date.valid) = true := by decide

/-- The deadlines that have passed on `asOf`. -/
def passed (asOf : Date) : List (String × String) :=
  (deadlines.filter fun d => (d.date).any (· < asOf)).map fun d => (d.art, d.path)

/-- On the date of the consolidated BV used here (8 March 2026), every deadline listed in
`deadlines` has run out except the two powers to tax, which end with 2035. The list is not
every date in Art. 196 and 197: Art. 196 Ziff. 14 Abs. 4 («bis längstens 31. Dezember 2030»,
conditional on an extension under Abs. 1) and the periods counted from a later act (Art. 197
Ziff. 9, 13 and 15) are not in it. -/
theorem passed_at_version :
    deadlines.length - (passed ⟨2026, 3, 8⟩).length = 2 ∧
    (deadlines.filter fun d => !(passed ⟨2026, 3, 8⟩).contains (d.art, d.path)).map (·.path)
      = ["Z13", "Z14/1"] := by
  decide

/-- Examples of the computed dates. -/
example : (deadlines.find? (·.path == "Z11/2")).bind (·.date) = some ⟨2017, 2, 9⟩ := by decide
example : (deadlines.find? (·.path == "Z16/2")).bind (·.date) = some ⟨2026, 1, 1⟩ := by decide
example : (deadlines.find? (·.path == "Z7" )).bind (·.date) = some ⟨2010, 1, 1⟩ := by decide

/-- Every provision cited in this module is in force (Art. 196 Ziff. 8 is
repealed and not cited). -/
theorem transitional_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("196", "Z4"), ("196", "Z6/2"), ("196", "Z7"), ("196", "Z13"), ("196", "Z14/1"),
       ("197", "Z7"), ("197", "Z8"), ("197", "Z10"), ("197", "Z11/1"), ("197", "Z11/2"),
       ("197", "Z12"), ("197", "Z14"), ("197", "Z16/2")] = true := by
  decide +kernel

/-- The list above is the list of deadlines. -/
theorem cited_are_the_deadlines :
    deadlines.map (fun d => (d.art, d.path)) =
      [("196", "Z4"), ("196", "Z6/2"), ("196", "Z7"), ("196", "Z13"), ("196", "Z14/1"),
       ("197", "Z7"), ("197", "Z8"), ("197", "Z10"), ("197", "Z11/1"), ("197", "Z11/2"),
       ("197", "Z12"), ("197", "Z14"), ("197", "Z16/2")] := by
  decide

end SwissLaw.BV.Transitional
