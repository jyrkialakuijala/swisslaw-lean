/-!
# The structural kernel: acts, articles, subdivisions, references

Every act in `SwissLaw.Gen` is generated from the official Akoma Ntoso XML that
Fedlex publishes (see `tools/generate.py`). An act is stated as data: its
articles, every subdivision below each article, and the status of each. The
cross-references read from the words of the act are stated beside it, and a
theorem checked by Lean's kernel (`decide`) states the exact list of references
that fail.

What such a theorem establishes, and what it does not:
* It proves, from the structure as generated, that every reference not in the
  fault list names an article (and, where given, a subdivision) that exists in
  the act, and that every reference in the fault list does not.
* It does not prove that the generator read the XML right, nor that a citation
  in the words was recognized as one: both are code, and their output is
  checked by tests, not by proof.

Paths name a subdivision below its article: `"1"` is Absatz 1, `"1/a"` is
Absatz 1 Buchstabe a, `"1/d/2"` is Absatz 1 Buchstabe d Ziffer 2, `"abis"` is
Buchstabe a^bis of an article without numbered paragraphs. `""` is the article
itself.

A reference carries the position of its target in the list it must be found
in. The kernel then checks one entry instead of searching the list, and
`Ref.ok_sound` shows that the check at the position implies existence.
-/

namespace SwissLaw.Fedlex

/-- Status of an article or subdivision, as the consolidated text shows it. -/
inductive Status where
  /-- Text in force. -/
  | inForce
  /-- Repealed («Aufgehoben»), kept as a placeholder («…») or as a bare note. -/
  | repealed
  /-- Enacted but not yet put into force: an article whose only text is a note that it
  enters into force later (MWSTV Art. 76, left out of the commencement of 1 January 2010 by
  Art. 167), or letters a note says enter into force after the version's date (MWSTV Art. 123
  Abs. 2 Bst. a, c, d, f, from 1 January 2027). -/
  | notYetInForce
  deriving DecidableEq, Repr, Inhabited

/-- One article: its designation (`"1"`, `"139b"`, `"197"`), its status, and
every subdivision below it as a path with its status. -/
structure Article where
  id : String
  status : Status
  subs : List (String × Status)
  /-- The marginal note (Sachüberschrift), «Banken» for BankG Art. 1a; empty when the article
  has none (it stands under a section heading) or when the text was read without them. -/
  heading : String := ""
  deriving Repr, Inhabited

/-- One consolidated act, as published on a given date. -/
structure Act where
  /-- Official abbreviation (`"BV"`, `"BankG"`). -/
  short : String
  /-- Number in the Classified Compilation (SR), e.g. `"952.0"`. -/
  sr : String
  /-- ELI of the consolidation, e.g. `"eli/cc/1999/404"`. -/
  eli : String
  /-- Date of the consolidated version (`YYYY-MM-DD`). -/
  version : String
  articles : List Article
  /-- The annexes, each as an `Article` with id «Anhang 2» («Anhang» when there is
  only one) and its numbered points (Ziffern «14.1») as subdivisions. -/
  annexes : List Article := []
  deriving Repr, Inhabited

/-- `l[i]`, if it exists. -/
def nth {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: as, n + 1 => nth as n

theorem nth_mem {α : Type} : ∀ (l : List α) (i : Nat) (x : α), nth l i = some x → x ∈ l
  | [], _, _, h => by simp [nth] at h
  | a :: _, 0, x, h => by simp [nth] at h; simp [h]
  | _ :: as, n + 1, x, h => List.mem_cons_of_mem _ (nth_mem as n x h)

namespace Article

/-- The subdivision `path` exists (`""` is the article itself). -/
def has (a : Article) (path : String) : Bool :=
  path == "" || a.subs.any (fun s => s.1 == path)

/-- The subdivision `path` exists and is in force. -/
def live (a : Article) (path : String) : Bool :=
  a.status == .inForce && (path == "" || a.subs.any (fun s => s.1 == path && s.2 == .inForce))

/-- How many subdivisions carry the path `path`; two would be a duplicate
designation. -/
def count (a : Article) (path : String) : Nat :=
  (a.subs.filter (fun s => s.1 == path)).length

end Article

/-- The article designations of an act, in order. -/
def Act.ids (x : Act) : List String := x.articles.map (·.id)

/-- A citation read from the words of the act.

* `site`: where it stands, as `"art/path"` (e.g. `"159/3/c"`).
* `text`: the words of the citation, as found.
* `art`, `path`: the article and subdivision cited (`path = ""` when only an
  article is cited).
* `artIdx`: position of `art` in the act's article list; the length of the list
  if the generator found no such article.
* `subIdx`: position of `path` in that article's subdivision list, or `none`
  when `path = ""`. -/
structure Ref where
  site : String
  text : String
  art : String
  path : String
  artIdx : Nat
  subIdx : Option Nat
  deriving Repr, Inhabited, DecidableEq

/-- How a reference fails. -/
inductive RefFault where
  /-- No article with this designation. -/
  | noArticle
  /-- The article exists, the subdivision does not. -/
  | noSubdivision
  /-- The target exists but is repealed. -/
  | repealed
  /-- The target exists but is not yet in force. -/
  | notYetInForce
  deriving DecidableEq, Repr

/-- The fault of citing a target that is not in force. -/
def Status.fault : Status → RefFault
  | .notYetInForce => .notYetInForce
  | _ => .repealed

/-- The fault of citing a subdivision an article does not have: its repeal, if the article is
repealed (a repealed article keeps no subdivisions), else that it has none such. -/
def Article.missingSub (a : Article) : RefFault :=
  if a.status == .inForce then .noSubdivision else a.status.fault

/-- Check a reference at the position it carries. `none`: it resolves to a
provision in force. -/
def Ref.check (x : Act) (r : Ref) : Option RefFault :=
  match nth x.articles r.artIdx with
  | none => some .noArticle
  | some a =>
    if a.id != r.art then some .noArticle
    else match r.subIdx with
      | none =>
        if r.path != "" then some a.missingSub
        else if a.status == .inForce then none else some a.status.fault
      | some i =>
        match nth a.subs i with
        | none => some a.missingSub
        | some s =>
          if s.1 != r.path then some a.missingSub
          else if a.status == .inForce && s.2 == .inForce then none
          else some (if a.status == .inForce then s.2.fault else a.status.fault)

/-- The references that fail, with the reason. -/
def faults (x : Act) (rs : List Ref) : List (String × String × RefFault) :=
  rs.filterMap fun r => (r.check x).map fun f => (r.site, r.text, f)

/-- A reference that passes names an article of the act, and a subdivision of
it that exists and is in force. -/
theorem Ref.ok_sound {x : Act} {r : Ref} (h : r.check x = none) :
    ∃ a ∈ x.articles, a.id = r.art ∧ a.live r.path = true := by
  unfold Ref.check at h
  split at h
  · simp at h
  · rename_i a ha
    refine ⟨a, nth_mem _ _ _ ha, ?_⟩
    by_cases hid : (a.id != r.art) = true
    · simp [hid] at h
    · simp only [hid, Bool.false_eq_true, ↓reduceIte] at h
      have hid' : a.id = r.art := by simpa using hid
      refine ⟨hid', ?_⟩
      split at h
      · by_cases hp : (r.path != "") = true
        · simp [hp] at h
        · have hp' : r.path = "" := by simpa using hp
          by_cases hs : (a.status == .inForce) = true
          · simp [Article.live, hs, hp']
          · simp [hp, hs] at h
      · rename_i i _
        split at h
        · simp at h
        · rename_i s hs
          by_cases hp : (s.1 != r.path) = true
          · simp [hp] at h
          · have hp' : s.1 = r.path := by simpa using hp
            by_cases hst : (a.status == .inForce && s.2 == .inForce) = true
            · simp only [Bool.and_eq_true] at hst
              simp only [Article.live, Bool.and_eq_true, Bool.or_eq_true, List.any_eq_true,
                beq_iff_eq]
              exact ⟨by simpa using hst.1, Or.inr ⟨s, nth_mem _ _ _ hs, hp', by simpa using hst.2⟩⟩
            · simp [hp, hst] at h

/-- If the fault list is empty, every reference resolves. -/
theorem faults_nil_sound {x : Act} {rs : List Ref} (h : faults x rs = []) :
    ∀ r ∈ rs, ∃ a ∈ x.articles, a.id = r.art ∧ a.live r.path = true := by
  intro r hr
  apply Ref.ok_sound
  unfold faults at h
  rw [List.filterMap_eq_nil_iff] at h
  have := h r hr
  simpa using this

/-! ## Citing the structure from the meaning layer -/

/-- The provision `art` (and subdivision `path`, `""` for the whole article)
exists in the act and is in force. An annex is cited as `("Anhang 2", "14.1")`. Hand-written modules use this to prove that
every provision they formalize is in the generated structure. -/
def Act.inForce (x : Act) (art path : String) : Bool :=
  x.articles.any (fun a => a.id == art && a.live path) ||
    x.annexes.any (fun a => a.id == art && a.live path)

/-- Every citation in the list, given as (article, path), is in force in the act. -/
def Act.allInForceSlow (x : Act) (cs : List (String × String)) : Bool :=
  cs.all fun c => x.inForce c.1 c.2

/-- One pass over the articles and the citations together, when the citations are in the
order of the articles: each article takes the citations of it at the head of the list. -/
def mergeInForce : List Article → List (String × String) → Bool
  | _, [] => true
  | [], _ :: _ => false
  | a :: as, cs =>
    (cs.takeWhile (fun c => c.1 == a.id)).all (fun c => a.live c.2) &&
      mergeInForce as (cs.dropWhile (fun c => c.1 == a.id))

/-- Every citation in the list, given as (article, path), is in force in the act. The
kernel decides it in one pass when the citations follow the order of the articles (a list
of a hundred citations of the BV in a second instead of eight); otherwise, or for annexes,
it searches for each. -/
def Act.allInForce (x : Act) (cs : List (String × String)) : Bool :=
  mergeInForce x.articles cs || x.allInForceSlow cs

theorem mem_takeWhile_pred {α : Type} (p : α → Bool) : ∀ (l : List α) (x : α),
    x ∈ l.takeWhile p → p x = true
  | [], _, h => by simp at h
  | y :: ys, x, h => by
    by_cases hy : p y = true
    · rw [List.takeWhile_cons_of_pos hy] at h
      rcases List.mem_cons.mp h with rfl | h'
      · exact hy
      · exact mem_takeWhile_pred p ys x h'
    · rw [List.takeWhile_cons_of_neg hy] at h
      simp at h

theorem mergeInForce_sound : ∀ (as : List Article) (cs : List (String × String)),
    mergeInForce as cs = true → ∀ c ∈ cs, as.any (fun a => a.id == c.1 && a.live c.2) = true
  | _, [], _, c, hc => by simp at hc
  | [], _ :: _, h, _, _ => by simp [mergeInForce] at h
  | a :: as, d :: ds, h, c, hc => by
    unfold mergeInForce at h
    simp only [Bool.and_eq_true, List.all_eq_true] at h
    obtain ⟨hmine, hrest⟩ := h
    have hsplit := List.takeWhile_append_dropWhile (p := fun c => c.1 == a.id) (l := d :: ds)
    rw [← hsplit] at hc
    rcases List.mem_append.mp hc with hm | hr
    · have hid : (c.1 == a.id) = true := mem_takeWhile_pred (fun c => c.1 == a.id) _ c hm
      have hl := hmine c hm
      simp only [List.any_cons, Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq]
      left
      exact ⟨(beq_iff_eq.mp hid).symm, hl⟩
    · have := mergeInForce_sound as _ hrest c hr
      simp only [List.any_cons, Bool.or_eq_true]
      exact Or.inr this

/-- `allInForce` means what it says, whichever way the kernel decided it. -/
theorem Act.allInForce_sound {x : Act} {cs : List (String × String)} (h : x.allInForce cs = true) :
    ∀ c ∈ cs, x.inForce c.1 c.2 = true := by
  intro c hc
  unfold Act.allInForce at h
  rcases Bool.or_eq_true_iff.mp h with hm | hs
  · have := mergeInForce_sound _ _ hm c hc
    unfold Act.inForce
    simp only [Bool.or_eq_true]
    exact Or.inl (by simpa using this)
  · unfold Act.allInForceSlow at hs
    exact List.all_eq_true.mp hs c hc

/-- A citation of an annex point: where it stands, as written, the annex and the
point (`""` for the whole annex). -/
structure AnnexRef where
  site : String
  text : String
  annex : String
  point : String
  deriving Repr, DecidableEq

/-- The citations of annex points that do not name a point in force. -/
def annexFaults (x : Act) (rs : List AnnexRef) : List (String × String) :=
  rs.filterMap fun r => if x.inForce r.annex r.point then none else some (r.site, r.text)

/-- If no annex citation faults, each names a point in force. -/
theorem annexFaults_nil_sound {x : Act} {rs : List AnnexRef} (h : annexFaults x rs = []) :
    ∀ r ∈ rs, x.inForce r.annex r.point = true := by
  intro r hr
  unfold annexFaults at h
  rw [List.filterMap_eq_nil_iff] at h
  have := h r hr
  by_cases hc : x.inForce r.annex r.point = true
  · exact hc
  · simp [hc] at this

/-! ## Numbering -/

/-- Article designations that occur more than once. -/
def duplicateArticles (x : Act) : List String :=
  (x.ids.filter fun i => (x.ids.filter (· == i)).length > 1).eraseDups

/-- Subdivision paths that occur more than once in the same article, as
`"art/path"`. -/
def duplicateSubs (x : Act) : List String :=
  x.articles.flatMap fun a =>
    ((a.subs.map (·.1)).filter fun p => a.count p > 1).eraseDups.map fun p => a.id ++ "/" ++ p

/-! ### Fast distinctness

Comparing every pair of designations as strings is slow in the kernel. The
check below compares numbers instead: each designation is mapped to a number,
and the numbers are compared. If the numbers are pairwise distinct, so are the
designations, whatever the map (`List.Nodup.of_map`), so the encoding needs no
proof of its own. -/

/-- A number standing for a string (base 1114113, one digit per character). -/
def strCode (s : String) : Nat :=
  s.toList.foldl (fun acc c => acc * 1114113 + c.toNat + 1) 0

/-- No number occurs twice. -/
def distinctNats : List Nat → Bool
  | [] => true
  | n :: ns => !ns.contains n && distinctNats ns

theorem distinctNats_nodup : ∀ {l : List Nat}, distinctNats l = true → l.Nodup
  | [], _ => List.nodup_nil
  | n :: ns, h => by
    simp only [distinctNats, Bool.and_eq_true, Bool.not_eq_true'] at h
    refine List.nodup_cons.mpr ⟨?_, distinctNats_nodup h.2⟩
    intro hm
    have : ns.contains n = true := List.contains_iff_mem.mpr hm
    rw [h.1] at this
    exact Bool.false_ne_true this

/-- If the images under any map are pairwise distinct, so are the elements. -/
theorem nodup_of_map {α β : Type} (f : α → β) {l : List α} (h : (l.map f).Nodup) : l.Nodup := by
  unfold List.Nodup at *
  rw [List.pairwise_map] at h
  exact h.imp fun hne heq => hne (congrArg f heq)

/-- The article designations of the act are pairwise distinct. -/
def Act.idsDistinct (x : Act) : Bool := distinctNats (x.ids.map strCode)

theorem Act.idsDistinct_nodup {x : Act} (h : x.idsDistinct = true) : x.ids.Nodup :=
  nodup_of_map strCode (distinctNats_nodup h)

/-- Within each article, the subdivision paths are pairwise distinct. -/
def Act.subsDistinct (x : Act) : Bool :=
  x.articles.all fun a => distinctNats (a.subs.map fun s => strCode s.1)

theorem Act.subsDistinct_nodup {x : Act} (h : x.subsDistinct = true) :
    ∀ a ∈ x.articles, (a.subs.map (·.1)).Nodup := by
  intro a ha
  have := List.all_eq_true.mp h a ha
  have hn := distinctNats_nodup this
  have e : (a.subs.map fun s => strCode s.1) = ((a.subs.map (·.1)).map strCode) := by
    simp [List.map_map, Function.comp_def]
  rw [e] at hn
  exact nodup_of_map strCode hn

end SwissLaw.Fedlex
