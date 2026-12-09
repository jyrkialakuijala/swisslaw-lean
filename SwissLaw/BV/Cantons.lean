import SwissLaw.Gen.BV
import SwissLaw.Basic

/-!
# Die Kantone — Art. 1, Art. 142 Abs. 4, Art. 150 Abs. 2 BV

Source: Bundesverfassung der Schweizerischen Eidgenossenschaft vom 18. April 1999
(SR 101), Stand 3. März 2024.
-/

namespace SwissLaw.BV

/-- **Art. 1 BV.** «Das Schweizervolk und die Kantone Zürich, Bern, Luzern, Uri,
Schwyz, Obwalden und Nidwalden, Glarus, Zug, Freiburg, Solothurn, Basel-Stadt und
Basel-Landschaft, Schaffhausen, Appenzell Ausserrhoden und Appenzell Innerrhoden,
St. Gallen, Graubünden, Aargau, Thurgau, Tessin, Waadt, Wallis, Neuenburg, Genf
und Jura bilden die Schweizerische Eidgenossenschaft.»

Constructors are the official two-letter abbreviations, in the order of Art. 1. -/
inductive Canton where
  | ZH | BE | LU | UR | SZ | OW | NW | GL | ZG | FR | SO | BS | BL
  | SH | AR | AI | SG | GR | AG | TG | TI | VD | VS | NE | GE | JU
deriving DecidableEq, Repr

namespace Canton

/-- All cantons, in the order of Art. 1 BV. -/
def all : List Canton :=
  [ZH, BE, LU, UR, SZ, OW, NW, GL, ZG, FR, SO, BS, BL,
   SH, AR, AI, SG, GR, AG, TG, TI, VD, VS, NE, GE, JU]

theorem mem_all (c : Canton) : c ∈ all := by
  cases c <;> simp [all]

/-- There are 26 cantons. -/
theorem card : all.length = 26 := rfl

/-- Sum of a quantity over all cantons. -/
def sum (f : Canton → Nat) : Nat := (all.map f).sum

/-- Unfolds `Canton.sum f` into its 26 summands. -/
theorem sum_eq (f : Canton → Nat) :
    sum f = f ZH + (f BE + (f LU + (f UR + (f SZ + (f OW + (f NW + (f GL + (f ZG +
      (f FR + (f SO + (f BS + (f BL + (f SH + (f AR + (f AI + (f SG + (f GR +
      (f AG + (f TG + (f TI + (f VD + (f VS + (f NE + (f GE + (f JU + 0))))))))))
      ))))))))))))))) := rfl

theorem le_sum (f : Canton → Nat) (c : Canton) : f c ≤ sum f := by
  have hf := sum_eq f
  cases c <;> omega

theorem sum_le_sum {f g : Canton → Nat} (h : ∀ c, f c ≤ g c) : sum f ≤ sum g := by
  have hf := sum_eq f
  have hg := sum_eq g
  have := h ZH; have := h BE; have := h LU; have := h UR; have := h SZ; have := h OW
  have := h NW; have := h GL; have := h ZG; have := h FR; have := h SO; have := h BS
  have := h BL; have := h SH; have := h AR; have := h AI; have := h SG; have := h GR
  have := h AG; have := h TG; have := h TI; have := h VD; have := h VS; have := h NE
  have := h GE; have := h JU
  omega

/-- If every canton contributes at least one, a single canton's share leaves
at least 25 for the others. -/
theorem add_25_le_sum {f : Canton → Nat} (h : ∀ c, 1 ≤ f c) (c : Canton) :
    f c + 25 ≤ sum f := by
  have hf := sum_eq f
  have := h ZH; have := h BE; have := h LU; have := h UR; have := h SZ; have := h OW
  have := h NW; have := h GL; have := h ZG; have := h FR; have := h SO; have := h BS
  have := h BL; have := h SH; have := h AR; have := h AI; have := h SG; have := h GR
  have := h AG; have := h TG; have := h TI; have := h VD; have := h VS; have := h NE
  have := h GE; have := h JU
  cases c <;> omega

/-- **Art. 142 Abs. 4 BV.** «Die Kantone Obwalden, Nidwalden, Basel-Stadt,
Basel-Landschaft, Appenzell Ausserrhoden und Appenzell Innerrhoden haben je eine
halbe Standesstimme.» The same six cantons are named in Art. 150 Abs. 2. -/
def hasHalfVote : Canton → Bool
  | OW | NW | BS | BL | AR | AI => true
  | _ => false

/-- Weight of the canton's vote (*Standesstimme*), counted in **half votes** so
that everything stays in `Nat`: 1 for the six cantons of Art. 142 Abs. 4, else 2. -/
def standesHalves (c : Canton) : Nat := if c.hasHalfVote then 1 else 2

/-- Total of all cantonal votes, in half votes. -/
def totalStandesHalves : Nat := sum standesHalves

/-- There are 23 Standesstimmen (46 half votes). -/
theorem totalStandesHalves_eq : totalStandesHalves = 46 := by decide

/-- Exactly six cantons have half a vote. -/
theorem halfVote_count : (all.filter hasHalfVote).length = 6 := by decide

/-- **Art. 150 Abs. 2 BV.** «Die Kantone Obwalden, Nidwalden, Basel-Stadt,
Basel-Landschaft, Appenzell Ausserrhoden und Appenzell Innerrhoden wählen je eine
Abgeordnete oder einen Abgeordneten; die übrigen Kantone wählen je zwei
Abgeordnete.» -/
def councilOfStatesSeats : Canton → Nat
  | OW | NW | BS | BL | AR | AI => 1
  | _ => 2

/-- **Art. 150 Abs. 1 BV** follows from Abs. 2 and Art. 1: «Der Ständerat besteht
aus 46 Abgeordneten der Kantone.» -/
theorem councilOfStates_total : sum councilOfStatesSeats = 46 := by decide

/-- A canton's seats in the Council of States equal its weight in half votes:
Art. 150 Abs. 2 and Art. 142 Abs. 4 draw the same line. -/
theorem councilOfStatesSeats_eq_standesHalves (c : Canton) :
    c.councilOfStatesSeats = c.standesHalves := by
  cases c <;> rfl

end Canton


/-- Every provision formalized in this module is in force in the generated
structure of the Constitution. -/
theorem cantons_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("1", ""), ("142", "4"), ("150", "2")] = true := by
  decide +kernel

end SwissLaw.BV
