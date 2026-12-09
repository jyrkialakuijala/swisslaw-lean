import SwissLaw.Kernel.Structure

/-!
# Rules layer: what each subdivision does

A `Norm` records, for one subdivision of an act, what kind of rule it states,
its words, and whether a formal model in this library reads it. The norms of
the articles the formal models cite are generated (`SwissLaw/Gen/Norms.lean`):

* `kind` is classified mechanically from the wording (modal verbs and set
  phrases), so it is a first sorting, not a legal qualification;
* `quote` is the subdivision's own text, cut at a word boundary, exactly as in
  the official XML;
* `modelled` is true when a module of the meaning layer cites the subdivision
  (or the whole article, or an enclosing paragraph) in its in-force theorem,
  and `models` names those modules. A subdivision nobody models stays
  `modelled := false`, so that the coverage figures remain honest.

`Override` records the relations between provisions that the text states in
set phrases: reservations, derogations, application by analogy, exceptions.
-/

namespace SwissLaw.Fedlex

inductive NormKind where
  | duty
  | prohibition
  | permission
  /-- A power of an authority: «Der Bundesrat regelt», «Die FINMA kann». -/
  | power
  | right
  | exemption
  | definition
  /-- A legal fiction outside a definitions article: «gilt als». -/
  | fiction
  | penalty
  | procedure
  /-- A legal effect or a statement of fact that none of the above fits. -/
  | effect
  deriving DecidableEq, Repr

structure Norm where
  /-- The subdivision, as in the generated structure (`""`: the article as a whole). -/
  path : String
  kind : NormKind
  quote : String
  modelled : Bool
  models : List String := []
  deriving Repr

/-- The norms of one article. -/
structure ArticleNorms where
  art : String
  norms : List Norm
  deriving Repr

/-- The paths that need an entry: every subdivision in force, or the article
itself when it has none. -/
def Article.normPaths (a : Article) : List String :=
  if a.subs.isEmpty then [""] else (a.subs.filter (·.2 == .inForce)).map (·.1)

/-- Coverage: each article listed exists, is in force, and has exactly one
entry for each subdivision in force, in order. -/
def coversArticle (x : Act) (an : ArticleNorms) : Bool :=
  match x.articles.find? (·.id == an.art) with
  | none => false
  | some a => a.status == .inForce && an.norms.map (·.path) == a.normPaths

def covers (x : Act) (ns : List ArticleNorms) : Bool := ns.all (coversArticle x)

/-- How many entries a formal model reads. -/
def modelledCount (ns : List ArticleNorms) : Nat :=
  (ns.flatMap (·.norms)).countP (·.modelled)

def normCount (ns : List ArticleNorms) : Nat := (ns.flatMap (·.norms)).length

inductive OverrideKind where
  /-- «vorbehalten bleibt», «unter Vorbehalt von». -/
  | reserves
  /-- «abweichend von», «in Abweichung von». -/
  | derogates
  /-- «gilt sinngemäss», «sind sinngemäss anwendbar». -/
  | appliesByAnalogy
  /-- «ausgenommen», «mit Ausnahme von». -/
  | excepts
  /-- «in Verbindung mit». -/
  | together
  deriving DecidableEq, Repr

/-- A relation the text states between the provision at `site` and the one it
cites. -/
structure Override where
  site : String
  kind : OverrideKind
  art : String
  path : String
  deriving Repr

/-- The overrides whose target is not a provision in force. -/
def badOverrides (x : Act) (os : List Override) : List String :=
  (os.filter fun o => !x.inForce o.art o.path).map (·.site)

end SwissLaw.Fedlex
