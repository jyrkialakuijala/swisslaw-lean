import SwissLaw.Money
import SwissLaw.Gen.FINIG

/-!
# Bewilligungskaskade und Verwalter von Kollektivvermögen — Art. 2, 5, 6, 12, 13 und 24 FINIG

Source: Bundesgesetz über die Finanzinstitute (Finanzinstitutsgesetz, FINIG)
vom 15. Juni 2018, SR 954.1, version of 1 October 2026.

Which licence also authorises which other activity (Art. 6), modelled as an
order on licences, and when a manager of collective assets counts only as a
portfolio manager (the de minimis thresholds of Art. 24 Abs. 2).

The cascade is not a chain: a bank licence does not cover the fund management
company, and the fund management company does not cover the trustee.
-/

namespace SwissLaw.FINIG

/-- **Art. 2 Abs. 1 FINIG.** «Finanzinstitute im Sinne dieses Gesetzes sind,
unabhängig von der Rechtsform: a. Vermögensverwalter (Art. 17 Abs. 1); b.
Trustees (Art. 17 Abs. 2); c. Verwalter von Kollektivvermögen (Art. 24); d.
Fondsleitungen (Art. 32); e. Wertpapierhäuser (Art. 41).»

Together with the bank licence of Art. 6 Abs. 1, these are the licences of
the cascade. The securities firm is split by **Art. 6 Abs. 2**, which attaches
the cascade only to the «Wertpapierhaus nach Artikel 41 Buchstabe a».

Reading adopted [FINIG Art. 6 Abs. 2]: a securities firm licence either includes the activity of
Art. 41 Bst. a («in eigenem Namen für Rechnung der Kundinnen und Kunden Effekten
handelt») or covers only Bst. b or c; Art. 6 says nothing about the relation
between the two, so neither covers the other here. -/
inductive Licence where
  /-- Art. 6 Abs. 1: «Bank im Sinne des BankG». -/
  | bank
  /-- Art. 41 Bst. a: securities firm trading for clients. -/
  | securitiesFirmClient
  /-- Art. 41 Bst. b or c only: own-account trading or market maker. -/
  | securitiesFirmOwnAccount
  /-- Art. 32: «Fondsleitung». -/
  | fundManagement
  /-- Art. 24: «Verwalter von Kollektivvermögen». -/
  | collectiveAssetsManager
  /-- Art. 17 Abs. 1: «Vermögensverwalter». -/
  | portfolioManager
  /-- Art. 17 Abs. 2: «Trustee». -/
  | trustee
  deriving DecidableEq, Repr

namespace Licence

/-- All licences. -/
def all : List Licence :=
  [bank, securitiesFirmClient, securitiesFirmOwnAccount, fundManagement,
   collectiveAssetsManager, portfolioManager, trustee]

theorem all_complete (l : Licence) : l ∈ all := by cases l <;> decide

/-- **Art. 6 FINIG** (*Bewilligungskaskade*). `covers a b`: the licence `a`
also authorises the activity of `b`. Every licence authorises its own activity.

* Abs. 1: «Die Bewilligung zur Tätigkeit als Bank im Sinne des BankG ermächtigt
  auch zur Tätigkeit als Wertpapierhaus, als Verwalter von Kollektivvermögen,
  als Vermögensverwalter und als Trustee.»
* Abs. 2: «Die Bewilligung zur Tätigkeit als Wertpapierhaus nach Artikel 41
  Buchstabe a ermächtigt auch zur Tätigkeit als Verwalter von
  Kollektivvermögen, als Vermögensverwalter und als Trustee.»
* Abs. 3: «Die Bewilligung zur Tätigkeit als Fondsleitung ermächtigt auch zur
  Tätigkeit als Verwalter von Kollektivvermögen und als Vermögensverwalter.»
* Abs. 4: «Die Bewilligung zur Tätigkeit als Verwalter von Kollektivvermögen
  ermächtigt auch zur Tätigkeit als Vermögensverwalter.»

Reading adopted [FINIG Art. 6 Abs. 1]: «als Wertpapierhaus» in Abs. 1 is unrestricted, so the bank
covers both kinds of securities firm. -/
def covers : Licence → Licence → Bool
  | a, b =>
    a == b ||
    match a, b with
    | bank, securitiesFirmClient | bank, securitiesFirmOwnAccount
    | bank, collectiveAssetsManager | bank, portfolioManager | bank, trustee => true
    | securitiesFirmClient, collectiveAssetsManager | securitiesFirmClient, portfolioManager
    | securitiesFirmClient, trustee => true
    | fundManagement, collectiveAssetsManager | fundManagement, portfolioManager => true
    | collectiveAssetsManager, portfolioManager => true
    | _, _ => false

instance : LE Licence := ⟨fun a b => covers b a = true⟩
instance (a b : Licence) : Decidable (a ≤ b) := inferInstanceAs (Decidable (covers b a = true))

/-- Reflexivity. -/
theorem covers_refl (a : Licence) : covers a a = true := by cases a <;> rfl

/-- Antisymmetry: two different licences never cover each other. -/
theorem covers_antisymm (a b : Licence) (h1 : covers a b = true) (h2 : covers b a = true) :
    a = b := by
  cases a <;> cases b <;> first | rfl | simp_all [covers]

/-- **Transitivity.** Coverage is transitive: a licence covers everything any
covered licence covers. The four paragraphs of Art. 6 already list every such
consequence explicitly (e.g. Abs. 1 names the portfolio manager although it
would follow from the bank → securities firm → manager of collective assets →
portfolio manager steps). -/
theorem covers_trans (a b c : Licence) (h1 : covers a b = true) (h2 : covers b c = true) :
    covers a c = true := by
  cases a <;> cases b <;> cases c <;> simp_all [covers]

/-- Coverage is a partial order on licences. -/
theorem partialOrder :
    (∀ a : Licence, a ≤ a) ∧ (∀ a b : Licence, a ≤ b → b ≤ a → a = b) ∧
    (∀ a b c : Licence, a ≤ b → b ≤ c → a ≤ c) :=
  ⟨covers_refl, fun a b h1 h2 => covers_antisymm a b h2 h1,
   fun a b c h1 h2 => covers_trans c b a h2 h1⟩

/-- The steps of the cascade that are not implied by others (the covering
relation of the order, read off the text). -/
def step : Licence → Licence → Bool
  | bank, securitiesFirmClient | bank, securitiesFirmOwnAccount => true
  | securitiesFirmClient, collectiveAssetsManager | securitiesFirmClient, trustee => true
  | fundManagement, collectiveAssetsManager => true
  | collectiveAssetsManager, portfolioManager => true
  | _, _ => false

/-- Reachability in at most `n` steps (enough: the longest chain has four
elements). -/
def reach : Nat → Licence → Licence → Bool
  | 0, a, b => a == b
  | n + 1, a, b => a == b || all.any fun m => step a m && reach n m b

/-- Art. 6 is exactly the reflexive-transitive closure of its six immediate
steps: the text adds nothing beyond what these steps entail, and omits nothing
they entail. -/
theorem covers_eq_closure_of_steps (a b : Licence) : covers a b = reach 3 a b := by
  cases a <;> cases b <;> decide

/-! ### Structural findings -/

/-- **Finding.** The bank licence does not cover the fund management company
(Art. 6 Abs. 1 omits it), and the fund management company does not cover the
bank: they are incomparable. -/
theorem bank_fundManagement_incomparable :
    covers bank fundManagement = false ∧ covers fundManagement bank = false := ⟨rfl, rfl⟩

/-- **Finding.** The fund management company covers neither the trustee nor
any securities firm; the manager of collective assets does not cover the
trustee. A trustee licence is reached only from a bank or a securities firm
under Art. 41 Bst. a. -/
theorem trustee_only_from_bank_or_client_firm (a : Licence) (h : covers a trustee = true) :
    a = bank ∨ a = securitiesFirmClient ∨ a = trustee := by
  cases a <;> simp_all [covers]

/-- **Finding.** A securities firm that only trades for its own account or as
market maker (Art. 41 Bst. b, c) gets nothing from the cascade. -/
theorem ownAccount_covers_only_itself (b : Licence)
    (h : covers securitiesFirmOwnAccount b = true) : b = securitiesFirmOwnAccount := by
  cases b <;> simp_all [covers]

/-- There is no greatest licence: none covers all others. -/
theorem no_top : ∀ a : Licence, ∃ b, covers a b = false := by
  intro a; cases a
  · exact ⟨fundManagement, rfl⟩
  all_goals exact ⟨bank, rfl⟩

/-- The portfolio manager and the trustee are minimal and incomparable to each
other. -/
theorem portfolioManager_trustee_minimal (b : Licence) :
    (covers portfolioManager b = true → b = portfolioManager) ∧
    (covers trustee b = true → b = trustee) ∧
    covers portfolioManager trustee = false ∧ covers trustee portfolioManager = false := by
  cases b <;> simp [covers]

/-- Everything a manager of collective assets may do, a fund management
company may do too. -/
theorem fundManagement_above_cam (b : Licence) (h : covers collectiveAssetsManager b = true) :
    covers fundManagement b = true :=
  covers_trans _ _ _ (by rfl) h

end Licence

open Licence

/-- **Art. 2 Abs. 2 Bst. j FINIG.** Not subject to the act: «Banken im Sinne des
Bankengesetzes vom 8. November 1934 (BankG).» Whether a licence is one of
those the FINIG itself grants (Art. 5 Abs. 1). -/
def Licence.underFINIG : Licence → Bool
  | bank => false
  | _ => true

/-- **Finding.** The top of the cascade, the bank, is outside the act: the
FINIG lets a licence it does not grant authorise activities it governs. -/
theorem bank_outside_but_covers :
    Licence.underFINIG bank = false ∧ covers bank portfolioManager = true := ⟨rfl, rfl⟩

/-- **Art. 12 FINIG.** «Wer hauptsächlich im Finanzbereich tätig ist, darf
folgende Tätigkeiten nur ausüben, wenn er über eine Bewilligung als
Wertpapierhaus nach diesem Gesetz oder als Bank nach dem BankG verfügt: a.
gewerbsmässig Effekten, die von Drittpersonen ausgegeben werden, übernehmen und
auf dem Primärmarkt öffentlich anbieten; b. gewerbsmässig Derivate in Form von
Effekten schaffen und auf dem Primärmarkt öffentlich anbieten.» -/
def Licence.allowsPrimaryMarket : Licence → Bool
  | bank | securitiesFirmClient | securitiesFirmOwnAccount => true
  | _ => false

/-- The primary-market permission is inherited upward along the cascade. -/
theorem primaryMarket_upward (a b : Licence) (hab : covers a b = true)
    (hb : b.allowsPrimaryMarket = true) : a.allowsPrimaryMarket = true := by
  cases a <;> cases b <;> simp_all [covers, Licence.allowsPrimaryMarket]

/-- **Art. 13 Abs. 2 FINIG.** «Die Bezeichnungen « … » dürfen Personen nur dann allein oder in Wortverbindungen in der
Firma, in der Umschreibung des Geschäftszwecks oder in Geschäftsunterlagen
verwenden, wenn sie über die entsprechende Bewilligung verfügen.» The
designations are those of the five financial institutions of Art. 2 Abs. 1.

Reading adopted [FINIG Art. 13 Abs. 2]: «die entsprechende Bewilligung» is the licence for that
activity, held directly or through the cascade of Art. 6 (which «ermächtigt
auch zur Tätigkeit als …»). The text leaves open whether a bank may call
itself «Vermögensverwalter»; on the other reading this function would be
equality. -/
def mayUseDesignation (held designation : Licence) : Bool := covers held designation

/-! ## De minimis managers of collective assets (Art. 24 Abs. 2) -/

/-- The collective investment schemes a manager manages (Art. 24 Abs. 1 Bst. a). -/
structure SchemeBook where
  /-- The investors are qualified «im Sinne von Artikel 10 Absatz 3 oder 3ter
  des Kollektivanlagengesetzes». -/
  qualifiedInvestorsOnly : Bool
  /-- Assets of the schemes managed, including those acquired through leverage. -/
  assets : CHF
  /-- The assets contain «Finanzinstrumente mit Hebelwirkung». -/
  leverage : Bool
  /-- The schemes grant a right of redemption within the first five years after
  the first investment. -/
  earlyRedemption : Bool
  deriving Repr

/-- The pension assets managed (Art. 24 Abs. 1 Bst. b). -/
structure PensionBook where
  /-- Assets of pension schemes managed, in total. -/
  assets : CHF
  /-- For each pension scheme: the assets managed for it in the mandatory
  area, and that scheme's assets. -/
  mandatory : List (CHF × CHF)
  deriving Repr

/-- **Art. 24 Abs. 2 Bst. a FINIG.** Counts as a portfolio manager: a manager of
collective investment schemes «deren Anlegerinnen und Anleger im Sinne von
Artikel 10 Absatz 3 oder 3ter des Kollektivanlagengesetzes vom 23. Juni 2006
qualifiziert sind und die eine der folgenden Voraussetzungen erfüllen:»
Ziff. 1: the assets, including those acquired with leverage, «betragen
insgesamt höchstens 100 Millionen Franken»; Ziff. 2: «Die verwalteten
Vermögenswerte der kollektiven Kapitalanlagen betragen insgesamt höchstens 500
Millionen Franken und enthalten keine Finanzinstrumente mit Hebelwirkung; die
kollektiven Kapitalanlagen gewähren kein Anrecht auf Rückzahlung in den ersten
fünf Jahren nach der Tätigung der ersten Anlage.» -/
def SchemeBook.deMinimis (s : SchemeBook) : Bool :=
  s.qualifiedInvestorsOnly &&
  (decide (s.assets ≤ 100000000) ||
   (decide (s.assets ≤ 500000000) && !s.leverage && !s.earlyRedemption))

/-- **Art. 24 Abs. 2 Bst. b FINIG.** Counts as a portfolio manager: a manager
«die Vermögenswerte von Vorsorgeeinrichtungen von insgesamt höchstens 100
Millionen Franken und im obligatorischen Bereich zudem höchstens 20 Prozent der
Vermögenswerte einer einzelnen Vorsorgeeinrichtung verwalten.»

Reading adopted [FINIG Art. 24 Abs. 2 Bst. b]: for every single pension scheme, the mandatory-area assets
managed for it are at most 20 % of that scheme's assets (the text does not say
whether «Vermögenswerte» means the scheme's total or only its mandatory
assets; the caller chooses by what it passes as the second component). -/
def PensionBook.deMinimis (p : PensionBook) : Bool :=
  decide (p.assets ≤ 100000000) &&
  p.mandatory.all fun (managed, whole) => decide (atMostRate managed whole (pct 20))

/-- What a manager manages for others: collective investment schemes, pension
schemes, or both. -/
structure CollectiveMandates where
  schemes : Option SchemeBook := none
  pensions : Option PensionBook := none
  deriving Repr

/-- **Art. 24 Abs. 2 FINIG**, for a manager with either or both kinds of
mandate. Reading adopted [FINIG Art. 24 Abs. 2]: each limb applies to its own kind of mandate, and a
manager with both counts as a portfolio manager only if both parts are within
their limits; the thresholds of Bst. a and Bst. b are not added together (the
text says nothing on combination). -/
def CollectiveMandates.deMinimis (m : CollectiveMandates) : Bool :=
  (m.schemes.isSome || m.pensions.isSome) &&
  (match m.schemes with | some s => s.deMinimis | none => true) &&
  (match m.pensions with | some p => p.deMinimis | none => true)

/-- The licence a manager of collective assets needs.

**Art. 24 Abs. 2**: de minimis managers «gelten» as portfolio managers.
**Art. 24 Abs. 3** «Vermögensverwalter nach Absatz 2 können eine Bewilligung als
Verwalter von Kollektivvermögen verlangen, sofern dies vom Staat verlangt wird,
in dem die kollektive Kapitalanlage gebildet oder angeboten oder die
Vorsorgeeinrichtung geführt wird.» (`foreignStateRequires`).
**Art. 5 Abs. 3** «Finanzinstitute nach Artikel 2 Absatz 1 Buchstabe c, die in
der Schweiz bereits einer gleichwertigen staatlichen Aufsicht unterstehen, sind
von der Bewilligungspflicht befreit.» (`equivalentSupervision`, *assessment*;
`none`: no licence needed). -/
def licenceNeeded (m : CollectiveMandates) (foreignStateRequires optIn : Bool := false)
    (equivalentSupervision : Bool := false) : Option Licence :=
  if m.deMinimis then
    some (if foreignStateRequires && optIn then .collectiveAssetsManager else .portfolioManager)
  else if equivalentSupervision then none
  else some .collectiveAssetsManager

/-- Shrinking the schemes' assets keeps a de minimis manager de minimis. -/
theorem schemes_mono (s : SchemeBook) (a : CHF) (ha : a ≤ s.assets)
    (h : s.deMinimis = true) : { s with assets := a }.deMinimis = true := by
  simp only [SchemeBook.deMinimis, Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq,
    Bool.not_eq_true'] at *
  obtain ⟨hq, h | ⟨⟨h1, h2⟩, h3⟩⟩ := h
  · exact ⟨hq, Or.inl (by omega)⟩
  · exact ⟨hq, Or.inr ⟨⟨by omega, h2⟩, h3⟩⟩

/-- With leverage, only the 100-million route of Ziff. 1 is open. -/
theorem leverage_limit (s : SchemeBook) (hl : s.leverage = true) :
    s.deMinimis = true ↔ s.qualifiedInvestorsOnly = true ∧ s.assets ≤ 100000000 := by
  simp [SchemeBook.deMinimis, hl]

/-- Up to 100 million francs, leverage and redemption rights do not matter. -/
theorem below_100m (s : SchemeBook) (hq : s.qualifiedInvestorsOnly = true)
    (ha : s.assets ≤ 100000000) : s.deMinimis = true := by
  simp [SchemeBook.deMinimis, hq, ha]

/-- Above 500 million francs, no manager of schemes is de minimis. -/
theorem above_500m (s : SchemeBook) (ha : 500000000 < s.assets) : s.deMinimis = false := by
  have h1 : ¬ s.assets ≤ 100000000 := by omega
  have h2 : ¬ s.assets ≤ 500000000 := by omega
  simp [SchemeBook.deMinimis, h1, h2]

/-- Retail investors exclude the de minimis rule whatever the size. -/
theorem retail_never_deMinimis (s : SchemeBook) (h : s.qualifiedInvestorsOnly = false) :
    s.deMinimis = false := by
  simp [SchemeBook.deMinimis, h]

/-- A de minimis manager never needs the licence of a manager of collective
assets unless it asks for it under Art. 24 Abs. 3. -/
theorem deMinimis_needs_only_pm (m : CollectiveMandates) (h : m.deMinimis = true) (e : Bool) :
    licenceNeeded m false false e = some .portfolioManager := by
  simp [licenceNeeded, h]

/-! ## Worked cases (invented parties) -/

/-- Manager A: 100 000 000 francs exactly, leveraged, qualified investors: de
minimis (Ziff. 1 says «höchstens»). One franc more and it needs a licence as
manager of collective assets. -/
example :
    let s : SchemeBook := ⟨true, 100000000, true, true⟩
    licenceNeeded { schemes := some s } = some .portfolioManager ∧
    licenceNeeded { schemes := some { s with assets := 100000001 } } =
      some .collectiveAssetsManager := by decide

/-- Manager B: 450 million francs in closed-ended unleveraged schemes for
qualified investors: de minimis under Ziff. 2; with an early redemption right
it is not. -/
example :
    let s : SchemeBook := ⟨true, 450000000, false, false⟩
    s.deMinimis = true ∧ { s with earlyRedemption := true }.deMinimis = false := by decide

/-- Manager C: 80 million francs for pension schemes, of which it manages
25 million in the mandatory area of Pension Scheme X with assets of 100
million: 25 % > 20 %, so it is not de minimis. -/
example :
    let p : PensionBook := ⟨80000000, [(25000000, 100000000)]⟩
    p.deMinimis = false ∧ { p with mandatory := [(20000000, 100000000)] }.deMinimis = true := by
  decide

/-- Bank D may act as portfolio manager and as trustee, but not as fund
management company; Fund Management Company E may act as manager of collective
assets but not as trustee. -/
example :
    covers bank portfolioManager = true ∧ covers bank trustee = true ∧
    covers bank fundManagement = false ∧
    covers fundManagement collectiveAssetsManager = true ∧ covers fundManagement trustee = false := by
  decide

/-- Every provision formalized in this module is in force in the generated
structure of FINIG. -/
theorem cascade_provisions_in_force :
    Gen.FINIG.act.allInForce
      [("2", "1"), ("2", "1/a"), ("2", "1/b"), ("2", "1/c"), ("2", "1/d"), ("2", "1/e"),
       ("2", "2/j"), ("5", "1"), ("5", "3"), ("6", "1"), ("6", "2"), ("6", "3"), ("6", "4"),
       ("12", "a"), ("12", "b"), ("13", "2"), ("17", "1"), ("17", "2"), ("24", "1/a"),
       ("24", "1/b"), ("24", "2"), ("24", "2/a"), ("24", "2/a/1"), ("24", "2/a/2"),
       ("24", "2/b"), ("24", "3"), ("32", ""), ("41", "a"), ("41", "b"), ("41", "c")] = true := by
  decide +kernel

end SwissLaw.FINIG
