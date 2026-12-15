import SwissLaw.Kernel.Structure

/-!
# Typed paths

The structure names a subdivision below its article by a string: `"1/d/2"` is Absatz 1
Buchstabe d Ziffer 2. This module gives those strings a type. A `Path` is a list of
segments, each a number with an optional Latin suffix or letter («2», «1bis», «5a»), a letter with an
optional suffix («c», «abis»), an item of the transitional provisions («Z14»), or a
decimal outline number («1.1.2», PfV Art. 20 and the annexes).

`Path.parse` reads a string, `Path.render` writes it back, and `Act.pathsWellFormed`
checks, for every subdivision of an act, that its path parses, renders back to the same
string, and that the subdivision containing it (its parent) is there as well. The
generated acts are checked in `SwissLaw.Gen.PathCheck`. The functions recurse on lists of
characters, so the kernel evaluates them.
-/

namespace SwissLaw.Fedlex

/-- The Latin ordinal suffixes of inserted provisions, «bis» to «vicies». -/
def suffixes : List String :=
  ["bis", "ter", "quater", "quinquies", "sexies", "septies", "octies", "novies", "decies",
   "undecies", "duodecies", "terdecies", "tredecies", "quaterdecies", "quindecies",
   "quinquiesdecies", "sexdecies", "sexiesdecies", "septiesdecies", "septdecies",
   "octiesdecies", "octodecies", "noviesdecies", "novodecies", "vicies"]

/-- One step of a path. -/
inductive Seg where
  /-- A paragraph or a point: «2», «1bis». -/
  | num (n : Nat) (suffix : String)
  /-- A letter: «c», «abis». -/
  | letter (l : Char) (suffix : String)
  /-- An item of the transitional provisions of the Constitution: «Z14». -/
  | trans (n : Nat)
  /-- A decimal outline number: «1.1.2». -/
  | dotted (parts : List Nat)
  /-- A class of creditors, «K2» for «zweite Klasse» (SchKG Art. 219 Abs. 4). -/
  | klass (n : Nat)
  deriving DecidableEq, Repr

/-- A subdivision below its article; `[]` is the article itself. -/
abbrev Path := List Seg

def natStr (n : Nat) : String := toString n

def Seg.render : Seg → String
  | .num n s => natStr n ++ s
  | .letter l s => String.ofList [l] ++ s
  | .trans n => "Z" ++ natStr n
  | .dotted ps => ".".intercalate (ps.map natStr)
  | .klass n => "K" ++ natStr n

/-- «erste» … «fünfte»: the ordinals of the classes of creditors. -/
def classOrdinal (n : Nat) : String :=
  match n with
  | 1 => "erste" | 2 => "zweite" | 3 => "dritte" | 4 => "vierte" | 5 => "fünfte"
  | _ => natStr n ++ "."

example : classOrdinal 1 = "erste" ∧ classOrdinal 3 = "dritte" ∧ classOrdinal 7 = "7." := by decide +kernel

namespace Path

def splitOn (sep : Char) : List Char → List (List Char)
  | [] => [[]]
  | c :: cs =>
    if c = sep then [] :: splitOn sep cs
    else match splitOn sep cs with
      | [] => [[c]]
      | s :: ss => (c :: s) :: ss

def isDigit (c : Char) : Bool := '0' ≤ c && c ≤ '9'
def isLower (c : Char) : Bool := 'a' ≤ c && c ≤ 'z'

/-- The leading digits and the rest. -/
def digits : List Char → List Char × List Char
  | c :: cs => if isDigit c then let (d, r) := digits cs; (c :: d, r) else ([], c :: cs)
  | [] => ([], [])

def natOf (ds : List Char) : Nat := ds.foldl (fun n c => 10 * n + (c.toNat - '0'.toNat)) 0

/-- A number without leading zero. -/
def numeral (ds : List Char) : Option Nat :=
  match ds with
  | [] => none
  | '0' :: _ :: _ => none
  | _ => if ds.all isDigit then some (natOf ds) else none

/-- No suffix, a Latin one, or a single letter («Ziff. 5a», FinfraG Art. 2 Bst. a). -/
def suffixOk (s : List Char) : Bool :=
  s.isEmpty || suffixes.contains (String.ofList s) || (s.length == 1 && s.all isLower)

/-- One segment from its characters. -/
def parseSeg (cs : List Char) : Option Seg :=
  match cs with
  | 'Z' :: ds => (numeral ds).map Seg.trans
  | 'K' :: ds => (numeral ds).map Seg.klass
  | c :: rest =>
    if isLower c then
      if suffixOk rest then some (.letter c (String.ofList rest)) else none
    else if isDigit c then
      if rest.contains '.' then
        (splitOn '.' cs).mapM numeral |>.bind fun ps => if ps.length ≥ 2 then some (.dotted ps) else none
      else
        let (d, s) := digits cs
        match numeral d with
        | some n => if suffixOk s then some (.num n (String.ofList s)) else none
        | none => none
    else none
  | [] => none

/-- A path from its string; `""` is the article itself. -/
def parse (s : String) : Option Path :=
  if s == "" then some [] else (splitOn '/' s.toList).mapM parseSeg

def render (p : Path) : String := "/".intercalate (p.map Seg.render)

/-- The subdivision containing this one; the article for a top-level one. -/
def parent (p : Path) : Path := p.dropLast

/-- `q` contains `p` (or is `p`). -/
def within (p q : Path) : Bool := q.isPrefixOf p

/-- The citation form, with the kind each segment has at its place: a number first is an
Absatz, a letter a Buchstabe, a number after a letter a Ziffer. -/
def cite (p : Path) : String :=
  " ".intercalate (go true p)
where
  go (first : Bool) : Path → List String
    | [] => []
    | s@(.num _ _) :: rest => ((if first then "Abs. " else "Ziff. ") ++ s.render) :: go false rest
    | s@(.letter _ _) :: rest => ("Bst. " ++ s.render) :: go false rest
    | .trans n :: rest => ("Ziff. " ++ natStr n) :: go false rest
    | s@(.dotted _) :: rest => ("Ziff. " ++ s.render) :: go false rest
    | .klass n :: rest => (classOrdinal n ++ " Klasse") :: go false rest

theorem parent_within (p : Path) : within p (parent p) = true := by
  unfold within parent
  induction p with
  | nil => rfl
  | cons a t ih =>
    cases t with
    | nil => rfl
    | cons b u =>
      simp only [List.dropLast_cons_cons, List.isPrefixOf, beq_self_eq_true, Bool.true_and]
      exact ih

example : parse "2/c/1" = some [.num 2 "", .letter 'c' "", .num 1 ""] := by decide +kernel
example : parse "4/K2/f" = some [.num 4 "", .klass 2, .letter 'f' ""] := by decide +kernel
example : cite [.num 4 "", .klass 2, .letter 'f' ""] = "Abs. 4 zweite Klasse Bst. f" := by decide +kernel
example : parse "1bis/abis" = some [.num 1 "bis", .letter 'a' "bis"] := by decide +kernel
example : parse "Z14/2" = some [.trans 14, .num 2 ""] := by decide +kernel
example : parse "1.1.2" = some [.dotted [1, 1, 2]] := by decide +kernel
example : parse "a/5a" = some [.letter 'a' "", .num 5 "a"] := by decide +kernel
example : parse "2/c/" = none ∧ parse "02" = none ∧ parse "1foo" = none := by decide +kernel
example : cite [.num 2 "", .letter 'c' "", .num 1 ""] = "Abs. 2 Bst. c Ziff. 1" := by decide +kernel

end Path

/-- Every subdivision's path parses and renders back to the same string, no designation
occurs twice, and the subdivision containing it is there too. -/
def Article.pathsWellFormed (a : Article) : Bool :=
  a.subs.all fun s =>
    match Path.parse s.1 with
    | none => false
    | some p => Path.render p == s.1 && a.count s.1 == 1 && a.has (Path.render (Path.parent p))

/-- The articles (not the annexes) of an act whose paths are not well formed. -/
def Act.pathFaults (x : Act) : List String :=
  (x.articles.filter (fun a => !a.pathsWellFormed)).map (·.id)

/-- A provision cited by a typed path is in force. -/
def Act.inForceAt (x : Act) (art : String) (p : Path) : Bool := x.inForce art p.render

end SwissLaw.Fedlex
