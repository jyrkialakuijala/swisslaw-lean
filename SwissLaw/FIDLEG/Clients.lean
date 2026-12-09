import SwissLaw.Money
import SwissLaw.Gen.FIDLEG

/-!
# Kundensegmentierung — Art. 4 und 5 FIDLEG

Source: Bundesgesetz über die Finanzdienstleistungen (Finanzdienstleistungsgesetz,
FIDLEG) vom 15. Juni 2019, SR 950.1, version of 1 October 2026.

Who counts as a retail, professional or institutional client, and which
declarations (opting-out, opting-in) move a client between segments.

Whether an entity has a «professionelle Tresorerie», or whether a declaration
is «glaubhaft», is an assessment the caller supplies.
-/

namespace SwissLaw.FIDLEG

/-- **Art. 4 Abs. 1 FIDLEG.** «Die Finanzdienstleister ordnen die Personen, für
die sie Finanzdienstleistungen erbringen, einem der folgenden Segmente zu:
a. Privatkundinnen und -kunden; b. professionelle Kunden; c. institutionelle
Kunden.» -/
inductive Segment where
  | retail
  | professional
  | institutional
  deriving DecidableEq, Repr

/-- The order of protection: retail clients are protected most. `a.le b`
means `a` is protected at least as much as `b`. -/
def Segment.rank : Segment → Nat
  | .retail => 0
  | .professional => 1
  | .institutional => 2

/-- **Art. 4 Abs. 5 FIDLEG.** «Als grosses Unternehmen gilt ein Unternehmen, das
zwei der folgenden Grössen überschreitet: a. Bilanzsumme von 20 Millionen
Franken; b. Umsatzerlös von 40 Millionen Franken; c. Eigenkapital von 2
Millionen Franken.» -/
structure CompanyFigures where
  balanceSheetTotal : CHF
  revenue : CHF
  equity : CHF
  deriving Repr

/-- «überschreitet»: strictly more than the amount. -/
def CompanyFigures.isLarge (f : CompanyFigures) : Bool :=
  let a := decide (20000000 < f.balanceSheetTotal)
  let b := decide (40000000 < f.revenue)
  let c := decide (2000000 < f.equity)
  (a && b) || (a && c) || (b && c)

/-- What a client is, as far as Art. 4 Abs. 3–4 and Art. 5 Abs. 4 distinguish.
Fields marked *assessment* are judgments supplied by the caller. -/
inductive ClientKind where
  /-- Abs. 3 Bst. a: «Finanzintermediäre nach dem Bankengesetz …, dem
  Finanzinstitutsgesetz … und dem KAG». -/
  | financialIntermediary
  /-- Abs. 3 Bst. b: «beaufsichtigte Versicherungseinrichtungen». -/
  | insurer
  /-- Abs. 3 Bst. c: «ausländische Kundinnen und Kunden, die einer prudenziellen
  Aufsicht unterstehen wie die Personen nach den Buchstaben a und b». -/
  | foreignSupervised
  /-- Abs. 3 Bst. d: «Zentralbanken». -/
  | centralBank
  /-- Abs. 3 Bst. e and Abs. 4: public-law body, institution or foundation.
  `nationalOrSupranational`: «nationale und supranationale öffentlich-rechtliche
  Körperschaften» (Abs. 4). `professionalTreasury`: *assessment*. -/
  | publicBody (nationalOrSupranational : Bool) (professionalTreasury : Bool)
  /-- Abs. 3 Bst. f: occupational pension scheme. -/
  | pensionFund (professionalTreasury : Bool)
  /-- Abs. 3 Bst. g and h: a company. -/
  | company (professionalTreasury : Bool) (figures : CompanyFigures)
  /-- Abs. 3 Bst. i and Art. 5 Abs. 1: «für vermögende Privatkundinnen und
  -kunden errichtete private Anlagestrukturen». -/
  | privateInvestmentStructure (professionalTreasury : Bool)
  /-- Art. 5 Abs. 4: «Schweizerische und ausländische kollektive
  Kapitalanlagen und deren Verwaltungsgesellschaften» not already covered by
  Art. 4 Abs. 3 Bst. a or c. -/
  | collectiveInvestmentScheme
  /-- A natural person. -/
  | naturalPerson
  deriving Repr

namespace ClientKind

/-- The letter of Art. 4 Abs. 3 under which the client is a professional
client, if any. -/
def professionalLetter : ClientKind → Option Char
  | financialIntermediary => some 'a'
  | insurer => some 'b'
  | foreignSupervised => some 'c'
  | centralBank => some 'd'
  | publicBody _ true => some 'e'
  | pensionFund true => some 'f'
  | company true _ => some 'g'
  | company false f => if f.isLarge then some 'h' else none
  | privateInvestmentStructure true => some 'i'
  | _ => none

/-- **Art. 4 Abs. 2–4 FIDLEG**, before any declaration.

Abs. 2: «Als Privatkundinnen und -kunden gelten Kundinnen und Kunden, die keine
professionellen Kunden sind.»

Abs. 4: «Als institutionelle Kunden gelten professionelle Kunden nach Absatz 3
Buchstaben a–d sowie nationale und supranationale öffentlich-rechtliche
Körperschaften mit professioneller Tresorerie.»

A company with a professional treasury that is also large falls under
Bst. g; the result is the same either way. -/
def statutorySegment (k : ClientKind) : Segment :=
  match k with
  | publicBody true true => .institutional
  | _ =>
    match k.professionalLetter with
    | some 'a' | some 'b' | some 'c' | some 'd' => .institutional
    | some _ => .professional
    | none => .retail

end ClientKind

/-- **Art. 5 Abs. 2 FIDLEG.** «Als vermögend im Sinne von Absatz 1 gilt, wer
glaubhaft erklärt, dass sie oder er: a. aufgrund der persönlichen Ausbildung
und der beruflichen Erfahrung oder aufgrund einer vergleichbaren Erfahrung im
Finanzsektor über die Kenntnisse verfügt, die notwendig sind, um die Risiken
der Anlagen zu verstehen, und über ein Vermögen von mindestens 500 000 Franken
verfügt; oder b. über ein Vermögen von mindestens 2 Millionen Franken verfügt.»

`knowledge` is the *assessment* of Bst. a; `assets` the amount declared. -/
def isWealthy (knowledge : Bool) (assets : CHF) : Bool :=
  (knowledge && decide (500000 ≤ assets)) || decide (2000000 ≤ assets)

/-- The declarations of Art. 5 FIDLEG. -/
inductive Declaration where
  /-- Abs. 1: a wealthy retail client (or a private investment structure set up
  for one) declares to be treated as professional (*Opting-out*). -/
  | optOut (knowledge : Bool) (assets : CHF)
  /-- Abs. 3 (pension schemes, companies with professional treasury) and Abs. 4
  (collective investment schemes): to be treated as institutional. -/
  | toInstitutional
  /-- Abs. 5: a professional client that is not institutional under Art. 4
  Abs. 4 declares to be treated as retail (*Opting-in*). -/
  | optIn
  /-- Abs. 6: an institutional client declares to be treated only as
  professional. -/
  | onlyProfessional
  deriving Repr

/-- Whether the declaration is open to a client of this kind, and the segment
that results. `none`: the declaration has no effect for this client.

Abs. 1: only retail clients that are natural persons or private investment
structures, and only if wealthy (Abs. 2).
Abs. 3: «Professionelle Kunden nach Artikel 4 Absatz 3 Buchstaben f und g».
Abs. 4: collective investment schemes not already institutional.
Abs. 5: professional clients «die keine institutionellen Kunden im Sinn von
Artikel 4 Absatz 4 sind».
Abs. 6: institutional clients.

Abs. 8 («Die Erklärungen … müssen schriftlich oder in anderer durch Text
nachweisbarer Form vorliegen») is a condition of form, assumed met here. -/
def Declaration.result (k : ClientKind) : Declaration → Option Segment
  | .optOut knowledge assets =>
    match k, k.statutorySegment with
    | .naturalPerson, .retail | .privateInvestmentStructure _, .retail =>
      if isWealthy knowledge assets then some .professional else none
    | _, _ => none
  | .toInstitutional =>
    match k.professionalLetter, k with
    | some 'f', _ | some 'g', _ => some .institutional
    | _, .collectiveInvestmentScheme => some .institutional
    | _, _ => none
  | .optIn =>
    if k.statutorySegment = .professional then some .retail else none
  | .onlyProfessional =>
    if k.statutorySegment = .institutional then some .professional else none

/-- The segment a client is in, after the declaration made (if any). A
declaration not open to the client leaves the statutory segment unchanged. -/
def segment (k : ClientKind) (d : Option Declaration) : Segment :=
  match d.bind (·.result k) with
  | some s => s
  | none => k.statutorySegment

/-! ## Consequences -/

/-- Every natural person is a retail client unless they opt out. -/
theorem naturalPerson_retail : ClientKind.naturalPerson.statutorySegment = .retail := rfl

/-- Opting out requires wealth: a natural person who is not wealthy stays a
retail client, whatever they declare. -/
theorem optOut_needs_wealth (d : Declaration) (knowledge : Bool) (assets : CHF)
    (hd : d = .optOut knowledge assets) (hw : isWealthy knowledge assets = false) :
    segment .naturalPerson (some d) = .retail := by
  subst hd
  simp [segment, Option.bind, Declaration.result, ClientKind.statutorySegment,
    ClientKind.professionalLetter, hw]

/-- With 2 million francs, knowledge is not needed. -/
theorem wealthy_of_two_million (k : Bool) (a : CHF) (h : 2000000 ≤ a) : isWealthy k a = true := by
  simp [isWealthy, h]

/-- Between 500 000 and 2 million francs, wealth requires the knowledge of
Art. 5 Abs. 2 Bst. a. -/
theorem wealthy_middle_iff (k : Bool) (a : Nat) (h : a < 2000000) :
    isWealthy k a = true ↔ k = true ∧ 500000 ≤ a := by
  have : ¬ 2000000 ≤ a := by omega
  simp [isWealthy, this]

/-- The defining equations, for case analysis below. -/
local macro "unfold_all" : tactic =>
  `(tactic| simp only [segment, Option.bind, Declaration.result, ClientKind.statutorySegment,
      ClientKind.professionalLetter, Segment.rank] at *)

/-- Is the client a collective investment scheme (Art. 5 Abs. 4)? -/
def ClientKind.isCollectiveScheme : ClientKind → Bool
  | .collectiveInvestmentScheme => true
  | _ => false

/-- A single declaration moves a client at most one step: retail ↔
professional, or professional ↔ institutional, with one exception, below. -/
theorem declaration_one_step (k : ClientKind) (d : Declaration) (s : Segment)
    (hk : k.isCollectiveScheme = false) (h : d.result k = some s) :
    (s.rank = k.statutorySegment.rank + 1) ∨ (s.rank + 1 = k.statutorySegment.rank) := by
  cases k with
  | publicBody n t =>
    cases n <;> cases t <;> cases d <;> unfold_all <;> (try simp_all) <;> (try subst_vars) <;>
      (try simp)
  | pensionFund t =>
    cases t <;> cases d <;> unfold_all <;> (try simp_all) <;> (try subst_vars) <;> (try simp)
  | company t f =>
    cases t <;> cases hl : f.isLarge <;> cases d <;> unfold_all <;> (try simp_all) <;>
      (try subst_vars) <;> (try simp)
  | privateInvestmentStructure t =>
    cases t <;> cases d <;> unfold_all <;> (try simp_all) <;>
      (try split at h) <;> (try simp_all) <;> (try subst_vars) <;> (try simp) <;>
      (try (obtain ⟨_, rfl⟩ := h; rfl))
  | naturalPerson =>
    cases d <;> unfold_all <;> (try simp_all) <;> (try split at h) <;> (try simp_all) <;>
      (try subst_vars) <;> (try simp) <;> (try (obtain ⟨_, rfl⟩ := h; rfl))
  | collectiveInvestmentScheme => simp [ClientKind.isCollectiveScheme] at hk
  | _ => cases d <;> unfold_all <;> (try simp_all) <;> (try subst_vars) <;> (try simp)

/-- The exception: under Art. 5 Abs. 4 a collective investment scheme that is
not already a professional client moves from retail directly to institutional
status, two steps in one declaration. -/
theorem collectiveScheme_two_steps :
    ClientKind.collectiveInvestmentScheme.statutorySegment = .retail ∧
    segment .collectiveInvestmentScheme (some .toInstitutional) = .institutional := by
  decide

/-- An institutional client under Art. 4 Abs. 4 cannot become a retail client
by a declaration of Art. 5: opting-in (Abs. 5) is not open to it, and Abs. 6
leads only to professional status.

Whether two declarations in sequence (first Abs. 6, then Abs. 5) could reach
retail status is not settled by the text: Abs. 5 excludes clients
«institutionellen Kunden im Sinn von Artikel 4 Absatz 4», which such a client remains.
This model applies each declaration to the statutory segment and so does not
allow the sequence. -/
theorem institutional_never_retail (k : ClientKind) (d : Declaration)
    (h : k.statutorySegment = .institutional) : segment k (some d) ≠ .retail := by
  have hk : k.isCollectiveScheme = false := by
    cases k <;> simp_all [ClientKind.isCollectiveScheme, ClientKind.statutorySegment,
      ClientKind.professionalLetter]
  have one := fun s hs => declaration_one_step k d s hk hs
  unfold segment
  simp only [Option.bind]
  cases hr : d.result k with
  | none => simp [h]
  | some s =>
    have := one s hr
    rw [h] at this
    intro hs
    subst hs
    simp [Segment.rank] at this

/-- Every provision formalized in this module is in force in the generated
structure of FIDLEG. -/
theorem clients_provisions_in_force :
    Gen.FIDLEG.act.allInForce
      [("4", "1"), ("4", "2"), ("4", "3/a"), ("4", "3/b"), ("4", "3/c"), ("4", "3/d"),
       ("4", "3/e"), ("4", "3/f"), ("4", "3/g"), ("4", "3/h"), ("4", "3/i"), ("4", "4"),
       ("4", "5/a"), ("4", "5/b"), ("4", "5/c"), ("5", "1"), ("5", "2/a"), ("5", "2/b"),
       ("5", "3"), ("5", "4"), ("5", "5"), ("5", "6"), ("5", "8")] = true := by decide +kernel

end SwissLaw.FIDLEG
