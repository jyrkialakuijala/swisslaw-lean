import SwissLaw.Gen.BV

/-!
# Grundrechte — Art. 7–36 BV

The first chapter of the second title, «Grundrechte», as a typed catalogue
(ROADMAP 2), and the conditions of Art. 36 for restricting a fundamental right
as a check over a described measure (ROADMAP 1).

What the text decides is formalized; what it leaves to judgment is an input,
marked *assessment*: whether a restriction is serious, whether there is a
danger, whether the means are suitable. The model says which paragraph of
Art. 36 a described restriction fails; it cannot say whether the description
is right.
-/

namespace SwissLaw.BV.Rights

/-! ## The catalogue (ROADMAP 2) -/

/-- Who bears a right, as the article names them. -/
inductive Bearer
  /-- «Jede Person», «Alle Menschen», «Niemand», or no bearer named («… ist
  gewährleistet»). -/
  | everyone
  /-- «Jeder Mensch» (Art. 10 Abs. 1–2), «Die Würde des Menschen» (Art. 7). -/
  | human
  /-- «Schweizerinnen und Schweizer» (Art. 24, 25 Abs. 1). -/
  | swiss
  /-- «Kinder und Jugendliche» (Art. 11). -/
  | young
  /-- «Wer in Not gerät und nicht in der Lage ist, für sich zu sorgen» (Art. 12). -/
  | inNeed
  /-- Employees and employers «sowie ihre Organisationen» (Art. 28). -/
  | socialPartners
  /-- A person in a procedure, in detention or in a criminal case (Art. 31, 32). -/
  | inProcedure
  deriving DecidableEq, Repr

/-- Whether a legal person can invoke the right.

Reading adopted [BV Art. 35 Abs. 1]: the text does not say. A legal person bears a right whose
content does not presuppose a human being (body, conscience, family, a life to
be supported); where a right has both kinds of content, `inPart`. This is the
common view in the literature, applied article by article; it is a reading,
not a rule of the text. -/
inductive LegalPersons
  | yes
  | inPart
  | no
  deriving DecidableEq, Repr

/-- One fundamental right: its article, an English name, its bearer and whether
legal persons can invoke it. -/
structure Right where
  art : String
  name : String
  bearer : Bearer
  legalPersons : LegalPersons
  deriving DecidableEq, Repr

/-- **Art. 7–34 BV.** The rights of the chapter «Grundrechte». Art. 10a («Verbot
der Verhüllung des eigenen Gesichts») stands in the chapter but confers no
right on anyone; Art. 35 and 36 are on how the rights act and how they may be
restricted. -/
def catalogue : List Right := [
  ⟨"7", "human dignity", .human, .no⟩,
  ⟨"8", "equality before the law", .everyone, .inPart⟩,
  ⟨"9", "protection against arbitrariness, good faith", .everyone, .yes⟩,
  ⟨"10", "life and personal freedom", .human, .no⟩,
  ⟨"11", "protection of children and young people", .young, .no⟩,
  ⟨"12", "help in distress", .inNeed, .no⟩,
  ⟨"13", "privacy", .everyone, .inPart⟩,
  ⟨"14", "marriage and family", .everyone, .no⟩,
  ⟨"15", "freedom of religion and conscience", .everyone, .inPart⟩,
  ⟨"16", "freedom of opinion and information", .everyone, .yes⟩,
  ⟨"17", "media freedom", .everyone, .yes⟩,
  ⟨"18", "freedom of language", .everyone, .inPart⟩,
  ⟨"19", "primary education", .everyone, .no⟩,
  ⟨"20", "academic freedom", .everyone, .yes⟩,
  ⟨"21", "artistic freedom", .everyone, .yes⟩,
  ⟨"22", "freedom of assembly", .everyone, .yes⟩,
  ⟨"23", "freedom of association", .everyone, .yes⟩,
  ⟨"24", "freedom of domicile", .swiss, .no⟩,
  ⟨"25", "protection against expulsion, extradition and deportation", .swiss, .no⟩,
  ⟨"26", "guarantee of ownership", .everyone, .yes⟩,
  ⟨"27", "economic freedom", .everyone, .yes⟩,
  ⟨"28", "freedom of the social partners to associate", .socialPartners, .yes⟩,
  ⟨"29", "general procedural guarantees", .everyone, .yes⟩,
  ⟨"29a", "access to the courts", .everyone, .yes⟩,
  ⟨"30", "judicial proceedings", .everyone, .yes⟩,
  ⟨"31", "deprivation of liberty", .inProcedure, .no⟩,
  ⟨"32", "criminal proceedings", .inProcedure, .inPart⟩,
  ⟨"33", "right of petition", .everyone, .yes⟩,
  ⟨"34", "political rights", .everyone, .no⟩
]

/-- The right of article `a`, if it is in the catalogue. -/
def find (a : String) : Option Right := catalogue.find? (·.art == a)

/-- The articles from `first` to `last` of the BV, in order. -/
def span (first last : String) : List String :=
  let ids := SwissLaw.Gen.BV.act.articles.map (·.id)
  (ids.dropWhile (· != first)).takeWhile (· != last)

/-- The catalogue is the chapter: every article from Art. 7 up to Art. 35, in
the order of the BV, except Art. 10a. A new article in the chapter breaks this
theorem until it is classified. -/
theorem catalogue_is_the_chapter :
    catalogue.map (·.art) = (span "7" "35").filter (· != "10a") := by
  decide +kernel

/-- Every right of the catalogue can be invoked by a natural person; a legal
person can invoke only some of them. -/
theorem some_rights_not_for_legal_persons :
    (catalogue.filter (·.legalPersons == .no)).map (·.art)
      = ["7", "10", "11", "12", "14", "19", "24", "25", "31", "34"] := by
  decide

/-- **Art. 24 BV.** «Schweizerinnen und Schweizer haben das Recht, sich an jedem
Ort des Landes niederzulassen.» The freedom of domicile is the one freedom of
the catalogue reserved to Swiss citizens (with the protection of Art. 25
Abs. 1). -/
theorem only_swiss :
    (catalogue.filter (·.bearer == .swiss)).map (·.art) = ["24", "25"] := by
  decide

/-! ## Restricting a fundamental right — Art. 36 (ROADMAP 1) -/

/-- The basis of a restriction in law. -/
inductive Basis
  /-- No basis in law. -/
  | none
  /-- A rule below the level of a law: an ordinance. -/
  | ordinance
  /-- A law in the formal sense, adopted by Parliament and subject to the
  referendum: «im Gesetz selbst». -/
  | formalLaw
  deriving DecidableEq, Repr

/-- A described measure that restricts a fundamental right. -/
structure Restriction where
  right : Right
  basis : Basis
  /-- *Assessment*: «Schwerwiegende Einschränkungen». -/
  serious : Bool
  /-- *Assessment*: «Fälle ernster, unmittelbarer und nicht anders abwendbarer
  Gefahr». -/
  danger : Bool
  /-- *Assessment*: justified «durch ein öffentliches Interesse». -/
  publicInterest : Bool
  /-- *Assessment*: justified «durch den Schutz von Grundrechten Dritter». -/
  protectsOthers : Bool
  /-- *Assessment*: the measure can reach its aim. -/
  suitable : Bool
  /-- *Assessment*: no milder measure would reach it. -/
  necessary : Bool
  /-- *Assessment*: the burden stands in a reasonable relation to the aim. -/
  reasonable : Bool
  /-- *Assessment*: the measure touches the core content of the right. -/
  touchesCore : Bool
  deriving DecidableEq, Repr

namespace Restriction

/-- **Art. 36 Abs. 1 BV.** «Einschränkungen von Grundrechten bedürfen einer
gesetzlichen Grundlage. Schwerwiegende Einschränkungen müssen im Gesetz selbst
vorgesehen sein. Ausgenommen sind Fälle ernster, unmittelbarer und nicht anders
abwendbarer Gefahr.»

Reading adopted [BV Art. 36 Abs. 1]: the exception of the third sentence replaces the legal basis
of the first two sentences, and nothing else. A measure taken in such a danger
must still meet Abs. 2–4. -/
def legalBasis (r : Restriction) : Bool :=
  r.danger || match r.basis with
    | .none => false
    | .ordinance => !r.serious
    | .formalLaw => true

/-- **Art. 36 Abs. 2 BV.** «Einschränkungen von Grundrechten müssen durch ein
öffentliches Interesse oder durch den Schutz von Grundrechten Dritter
gerechtfertigt sein.» -/
def justified (r : Restriction) : Bool := r.publicInterest || r.protectsOthers

/-- **Art. 36 Abs. 3 BV.** «Einschränkungen von Grundrechten müssen
verhältnismässig sein.»

Reading adopted [BV Art. 36 Abs. 3]: proportionality has the three parts of the case law of the
Federal Supreme Court: suitability, necessity and reasonableness. The text
names none of them. -/
def proportionate (r : Restriction) : Bool := r.suitable && r.necessary && r.reasonable

/-- **Art. 36 Abs. 4 BV.** «Der Kerngehalt der Grundrechte ist unantastbar.» -/
def respectsCore (r : Restriction) : Bool := !r.touchesCore

/-- The paragraphs of Art. 36 that the restriction fails, in order. -/
def defects (r : Restriction) : List String :=
  (if r.legalBasis then [] else ["Art. 36 Abs. 1"]) ++
  (if r.justified then [] else ["Art. 36 Abs. 2"]) ++
  (if r.proportionate then [] else ["Art. 36 Abs. 3"]) ++
  (if r.respectsCore then [] else ["Art. 36 Abs. 4"])

/-- The restriction meets Art. 36. -/
def permissible (r : Restriction) : Bool := r.defects.isEmpty

theorem permissible_iff (r : Restriction) :
    r.permissible = true ↔
      r.legalBasis = true ∧ r.justified = true ∧ r.proportionate = true ∧ r.respectsCore = true := by
  unfold permissible defects
  cases r.legalBasis <;> cases r.justified <;> cases r.proportionate <;> cases r.respectsCore <;> decide

/-- **Abs. 4.** Nothing justifies touching the core content: not a law, not an
interest, not a danger. -/
theorem core_is_absolute (r : Restriction) (h : r.touchesCore = true) :
    r.permissible = false := by
  cases hp : r.permissible
  · rfl
  · have := ((permissible_iff r).1 hp).2.2.2
    simp [respectsCore, h] at this

/-- **Abs. 1, second sentence.** A serious restriction resting on an ordinance
alone fails, unless there is a danger of the third sentence. -/
theorem serious_needs_formal_law (r : Restriction) (hs : r.serious = true)
    (hb : r.basis = .ordinance) (hd : r.danger = false) : r.permissible = false := by
  cases hp : r.permissible
  · rfl
  · have := ((permissible_iff r).1 hp).1
    simp [legalBasis, hs, hb, hd] at this

/-- **Abs. 1, third sentence**, as read: the danger replaces the legal basis,
not the justification. A measure in a danger, without public interest and
protecting no one's rights, fails. -/
theorem danger_does_not_justify (r : Restriction) (hp : r.publicInterest = false)
    (ho : r.protectsOthers = false) : r.permissible = false := by
  cases h : r.permissible
  · rfl
  · have := ((permissible_iff r).1 h).2.1
    simp [justified, hp, ho] at this

/-- A danger supplies the legal basis whatever the basis is. -/
theorem danger_supplies_basis (r : Restriction) (hd : r.danger = true) :
    r.legalBasis = true := by
  simp [legalBasis, hd]

end Restriction

/-! ## Examples -/

private def economicFreedom : Right := (find "27").getD ⟨"", "", .everyone, .no⟩

/-- A described measure: the FINMA bars a person from acting in a management
position at a supervised institution (an activity ban under Art. 33 Abs. 1
FINMAG, for at most five years under Abs. 2). It restricts economic freedom; it is serious and rests on a
law in the formal sense; it protects creditors and the functioning of the
markets; it is assumed suitable, necessary and reasonable. -/
def activityBan : Restriction :=
  { right := economicFreedom, basis := .formalLaw, serious := true, danger := false,
    publicInterest := true, protectsOthers := false,
    suitable := true, necessary := true, reasonable := true, touchesCore := false }

example : activityBan.right.art = "27" := by decide
example : activityBan.permissible = true := by decide

/-- The same ban laid down only in an ordinance fails the second sentence of
Abs. 1. -/
example : { activityBan with basis := .ordinance }.defects = ["Art. 36 Abs. 1"] := by decide

/-- A ban for the full five years of Art. 33 Abs. 2 FINMAG, where one year
would reach the aim, fails necessity, and so Abs. 3. -/
example : { activityBan with necessary := false }.defects = ["Art. 36 Abs. 3"] := by decide

/-- Every provision of Art. 7–36 BV cited in this module is in force. -/
theorem rights_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("7", ""), ("8", ""), ("9", ""), ("10", ""), ("11", ""), ("12", ""), ("13", ""), ("14", ""),
       ("15", ""), ("16", ""), ("17", ""), ("18", ""), ("19", ""), ("20", ""), ("21", ""),
       ("22", ""), ("23", ""), ("24", "1"), ("25", "1"), ("26", ""), ("27", ""), ("28", "1"),
       ("29", ""), ("29a", ""), ("30", ""), ("31", ""), ("32", ""), ("33", ""), ("34", ""),
       ("36", "1"), ("36", "2"), ("36", "3"), ("36", "4")] = true := by
  decide +kernel

end SwissLaw.BV.Rights
